import Foundation
import Compression
import PDFKit

enum FileImportHelper {
    /// Reads a user-picked file (.xlsx, .csv, .txt, .pdf, .json, etc.) into a ChatAttachment for Sai vặt.
    static func loadFileAttachment(from url: URL) -> ChatAttachment? {
        let accessed = url.startAccessingSecurityScopedResource()
        defer {
            if accessed { url.stopAccessingSecurityScopedResource() }
        }

        let name = url.lastPathComponent
        let ext = url.pathExtension.lowercased()

        // 1. Excel (.xlsx) -> extract sheet text natively via ZIP + XML
        if ext == "xlsx" {
            if let data = try? Data(contentsOf: url) {
                let text = extractTextFromXLSX(data: data)
                return ChatAttachment(
                    displayName: name,
                    mimeType: "text/csv",
                    extractedText: text.isEmpty ? "(File Excel trống hoặc không đọc được dữ liệu)" : text
                )
            }
        }

        // 2. PDF -> extract text via PDFKit (and attach base64 if <= 4 MB)
        if ext == "pdf" {
            var extracted = ""
            if let pdf = PDFDocument(url: url) {
                for i in 0..<min(pdf.pageCount, 30) {
                    if let pageText = pdf.page(at: i)?.string {
                        extracted += pageText + "\n"
                    }
                }
            }
            var base64: String? = nil
            if let data = try? Data(contentsOf: url), data.count <= 4 * 1024 * 1024 {
                base64 = data.base64EncodedString()
            }
            return ChatAttachment(
                displayName: name,
                mimeType: "application/pdf",
                extractedText: extracted.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? nil : String(extracted.prefix(15000)),
                inlineDataBase64: base64
            )
        }

        // 3. Plain text / CSV / JSON / Markdown
        if ["csv", "txt", "md", "json", "tsv"].contains(ext) {
            if let text = try? String(contentsOf: url, encoding: .utf8) {
                return ChatAttachment(
                    displayName: name,
                    mimeType: "text/plain",
                    extractedText: String(text.prefix(15000))
                )
            }
        }

        // 4. Fallback: try UTF-8 text or raw base64 if small
        if let data = try? Data(contentsOf: url) {
            if let text = String(data: data, encoding: .utf8) {
                return ChatAttachment(
                    displayName: name,
                    mimeType: "text/plain",
                    extractedText: String(text.prefix(15000))
                )
            }
            if data.count <= 4 * 1024 * 1024 {
                return ChatAttachment(
                    displayName: name,
                    mimeType: "application/octet-stream",
                    inlineDataBase64: data.base64EncodedString()
                )
            }
        }
        return nil
    }

    // MARK: - Lightweight Native XLSX Reader (ZIP + Deflate + XML)
    private static func extractTextFromXLSX(data: Data) -> String {
        let entries = unzipEntries(from: data)
        var sharedStrings: [String] = []
        if let ssData = entries["xl/sharedStrings.xml"] {
            sharedStrings = parseSharedStrings(data: ssData)
        }

        let sheetKeys = entries.keys
            .filter { $0.hasPrefix("xl/worksheets/sheet") && $0.hasSuffix(".xml") }
            .sorted()

        var outputLines: [String] = []
        for key in sheetKeys {
            guard let sheetData = entries[key] else { continue }
            let rows = parseWorksheet(data: sheetData, sharedStrings: sharedStrings)
            if !rows.isEmpty {
                outputLines.append("--- \(key) ---")
                for row in rows.prefix(120) {
                    outputLines.append(row.joined(separator: " | "))
                }
            }
        }
        return String(outputLines.joined(separator: "\n").prefix(15000))
    }

    private static func unzipEntries(from data: Data) -> [String: Data] {
        var result: [String: Data] = [:]
        let bytes = [UInt8](data)
        let count = bytes.count
        var offset = 0

        // Local file header signature: 0x04034b50
        while offset + 30 <= count {
            guard bytes[offset] == 0x50,
                  bytes[offset + 1] == 0x4B,
                  bytes[offset + 2] == 0x03,
                  bytes[offset + 3] == 0x04 else {
                break
            }

            let compressionMethod = readUInt16(bytes, offset + 8)
            let compressedSize = Int(readUInt32(bytes, offset + 18))
            let uncompressedSize = Int(readUInt32(bytes, offset + 22))
            let nameLen = Int(readUInt16(bytes, offset + 26))
            let extraLen = Int(readUInt16(bytes, offset + 28))

            let nameStart = offset + 30
            let dataStart = nameStart + nameLen + extraLen
            guard dataStart <= count else { break }

            let nameData = Data(bytes[nameStart..<(nameStart + nameLen)])
            let fileName = String(data: nameData, encoding: .utf8) ?? ""

            // Handle data descriptor (compressedSize == 0) by scanning for next PK header
            var actualCompressedSize = compressedSize
            if actualCompressedSize == 0 && compressionMethod == 8 {
                var scan = dataStart
                while scan + 4 <= count {
                    if bytes[scan] == 0x50 && bytes[scan + 1] == 0x4B &&
                        ((bytes[scan + 2] == 0x03 && bytes[scan + 3] == 0x04) ||
                         (bytes[scan + 2] == 0x01 && bytes[scan + 3] == 0x02) ||
                         (bytes[scan + 2] == 0x07 && bytes[scan + 3] == 0x08)) {
                        break
                    }
                    scan += 1
                }
                actualCompressedSize = max(0, scan - dataStart)
            }

            let dataEnd = min(count, dataStart + actualCompressedSize)
            if fileName.hasSuffix(".xml") && dataEnd > dataStart {
                let slice = Data(bytes[dataStart..<dataEnd])
                if compressionMethod == 0 {
                    result[fileName] = slice
                } else if compressionMethod == 8 {
                    let expected = max(uncompressedSize, actualCompressedSize * 8, 65536)
                    if let decompressed = inflateRaw(slice, expectedSize: expected) {
                        result[fileName] = decompressed
                    }
                }
            }

            offset = dataEnd
            // Skip optional 16-byte data descriptor (0x08074b50)
            if offset + 16 <= count &&
                bytes[offset] == 0x50 && bytes[offset + 1] == 0x4B &&
                bytes[offset + 2] == 0x07 && bytes[offset + 3] == 0x08 {
                offset += 16
            }
        }
        return result
    }

    private static func inflateRaw(_ compressed: Data, expectedSize: Int) -> Data? {
        let destCapacity = max(expectedSize, 65536)
        let destBuffer = UnsafeMutablePointer<UInt8>.allocate(capacity: destCapacity)
        defer { destBuffer.deallocate() }

        let decodedSize = compressed.withUnsafeBytes { srcPtr -> Int in
            guard let base = srcPtr.bindMemory(to: UInt8.self).baseAddress else { return 0 }
            return compression_decode_buffer(destBuffer, destCapacity, base, compressed.count, nil, COMPRESSION_ZLIB)
        }
        guard decodedSize > 0 else { return nil }
        return Data(bytes: destBuffer, count: decodedSize)
    }

    private static func readUInt16(_ b: [UInt8], _ i: Int) -> UInt16 {
        UInt16(b[i]) | (UInt16(b[i + 1]) << 8)
    }

    private static func readUInt32(_ b: [UInt8], _ i: Int) -> UInt32 {
        UInt32(b[i]) | (UInt32(b[i + 1]) << 8) | (UInt32(b[i + 2]) << 16) | (UInt32(b[i + 3]) << 24)
    }

    private static func parseSharedStrings(data: Data) -> [String] {
        let delegate = SharedStringsXMLDelegate()
        let parser = XMLParser(data: data)
        parser.delegate = delegate
        parser.parse()
        return delegate.strings
    }

    private static func parseWorksheet(data: Data, sharedStrings: [String]) -> [[String]] {
        let delegate = WorksheetXMLDelegate(sharedStrings: sharedStrings)
        let parser = XMLParser(data: data)
        parser.delegate = delegate
        parser.parse()
        return delegate.rows
    }
}

private final class SharedStringsXMLDelegate: NSObject, XMLParserDelegate {
    var strings: [String] = []
    private var currentSI = ""
    private var inT = false

    func parser(_ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?, qualifiedName qName: String?, attributes attributeDict: [String: String] = [:]) {
        if elementName == "si" { currentSI = "" }
        if elementName == "t" { inT = true }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        if inT { currentSI += string }
    }

    func parser(_ parser: XMLParser, didEndElement elementName: String, namespaceURI: String?, qualifiedName qName: String?) {
        if elementName == "t" { inT = false }
        if elementName == "si" { strings.append(currentSI) }
    }
}

private final class WorksheetXMLDelegate: NSObject, XMLParserDelegate {
    let sharedStrings: [String]
    var rows: [[String]] = []
    private var currentRow: [String] = []
    private var currentCellType: String = ""
    private var currentValue: String = ""
    private var inValue = false

    init(sharedStrings: [String]) {
        self.sharedStrings = sharedStrings
    }

    func parser(_ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?, qualifiedName qName: String?, attributes attributeDict: [String: String] = [:]) {
        if elementName == "row" { currentRow = [] }
        if elementName == "c" {
            currentCellType = attributeDict["t"] ?? ""
            currentValue = ""
        }
        if elementName == "v" || elementName == "t" { inValue = true }
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        if inValue { currentValue += string }
    }

    func parser(_ parser: XMLParser, didEndElement elementName: String, namespaceURI: String?, qualifiedName qName: String?) {
        if elementName == "v" || elementName == "t" { inValue = false }
        if elementName == "c" {
            let trimmed = currentValue.trimmingCharacters(in: .whitespacesAndNewlines)
            if currentCellType == "s", let idx = Int(trimmed), idx < sharedStrings.count {
                currentRow.append(sharedStrings[idx])
            } else if !trimmed.isEmpty {
                currentRow.append(trimmed)
            }
        }
        if elementName == "row" && !currentRow.isEmpty {
            rows.append(currentRow)
        }
    }
}
