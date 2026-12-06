import SwiftUI
import PhotosUI
import UniformTypeIdentifiers
import UIKit

struct AssistantChatView: View {
    @EnvironmentObject var store: DataStore
    @EnvironmentObject var security: SecurityManager
    @Binding var showSearch: Bool
    @Binding var showSettings: Bool

    @State private var inputText: String = ""
    @State private var isSending: Bool = false
    @State private var pendingAttachments: [ChatAttachment] = []
    @State private var selectedPhotoItems: [PhotosPickerItem] = []
    @State private var showFileImporter: Bool = false
    @State private var isLoadingAttachment: Bool = false

    private let suggestions = [
        "Ý tưởng clip 1 ngày tối giản ổn không bạn?",
        "8h tối mai nhắc mình quay video",
        "Đổi công việc thành Freelancer ở Sài Gòn",
        "Tạo plan cuối tuần gồm dọn phòng, edit clip"
    ]

    private var canSend: Bool {
        (!inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || !pendingAttachments.isEmpty) && !isSending && !isLoadingAttachment
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.background.ignoresSafeArea()

                VStack(spacing: 0) {
                    // Status banner
                    HStack(spacing: 8) {
                        let hasKey = !security.getGeminiAPIKey().isEmpty
                        Circle()
                            .fill(hasKey ? AppTheme.accent : AppTheme.warning)
                            .frame(width: 8, height: 8)
                        Text(hasKey ? "Gemini AI đã kết nối • Hỗ trợ ảnh, video & file" : "Chế độ offline (Dán Gemini API Key trong Cài đặt để dùng full AI)")
                            .font(.caption)
                            .foregroundColor(AppTheme.textSecondary)
                            .lineLimit(1)
                        Spacer()
                        if !hasKey {
                            Button("Cài đặt") { showSettings = true }
                                .font(.caption.weight(.bold))
                                .foregroundColor(AppTheme.accent)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(AppTheme.surface)

                    // Messages list
                    ScrollViewReader { proxy in
                        ScrollView {
                            LazyVStack(spacing: 12) {
                                ForEach(store.chatMessages) { msg in
                                    messageBubble(msg)
                                        .id(msg.id)
                                }
                                if isSending {
                                    HStack {
                                        ProgressView()
                                            .tint(AppTheme.accent)
                                        Text("Sai vặt đang nghĩ...")
                                            .font(.caption)
                                            .foregroundColor(AppTheme.textSecondary)
                                        Spacer()
                                    }
                                    .padding(.horizontal, 16)
                                }
                            }
                            .padding(.vertical, 14)
                        }
                        .onChange(of: store.chatMessages.count) { _ in
                            if let lastId = store.chatMessages.last?.id {
                                withAnimation {
                                    proxy.scrollTo(lastId, anchor: .bottom)
                                }
                            }
                        }
                    }

                    // Quick suggestion chips
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(suggestions, id: \.self) { chip in
                                Button {
                                    inputText = chip
                                    sendCurrentMessage()
                                } label: {
                                    Text(chip)
                                        .font(.caption)
                                        .foregroundColor(.white)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 7)
                                        .background(AppTheme.surfaceElevated)
                                        .clipShape(Capsule())
                                        .overlay(Capsule().stroke(AppTheme.border, lineWidth: 1))
                                }
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                    }

                    // Pending attachments preview bar
                    if !pendingAttachments.isEmpty || isLoadingAttachment {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                if isLoadingAttachment {
                                    HStack(spacing: 6) {
                                        ProgressView().tint(AppTheme.accent)
                                        Text("Đang đọc tệp...")
                                            .font(.caption2)
                                            .foregroundColor(AppTheme.textSecondary)
                                    }
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(AppTheme.surfaceElevated)
                                    .clipShape(Capsule())
                                }

                                ForEach(pendingAttachments) { att in
                                    HStack(spacing: 6) {
                                        Image(systemName: att.isImage ? "photo.fill" : (att.isVideo ? "video.fill" : "doc.text.fill"))
                                            .font(.caption)
                                            .foregroundColor(AppTheme.accent)
                                        Text(att.displayName)
                                            .font(.caption2.weight(.medium))
                                            .foregroundColor(.white)
                                            .lineLimit(1)
                                        Button {
                                            if let saved = att.savedMedia {
                                                MediaStorageManager.shared.deleteAttachment(saved)
                                            }
                                            pendingAttachments.removeAll { $0.id == att.id }
                                        } label: {
                                            Image(systemName: "xmark.circle.fill")
                                                .font(.caption)
                                                .foregroundColor(AppTheme.textSecondary)
                                        }
                                    }
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(AppTheme.surfaceElevated)
                                    .clipShape(Capsule())
                                    .overlay(Capsule().stroke(AppTheme.accent.opacity(0.4), lineWidth: 1))
                                }
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 6)
                        }
                        .background(AppTheme.surface)
                    }

                    // Input bar with Photo/Video picker + File picker + TextField + Send
                    HStack(spacing: 8) {
                        PhotosPicker(
                            selection: $selectedPhotoItems,
                            maxSelectionCount: 3,
                            matching: .any(of: [.images, .videos])
                        ) {
                            Image(systemName: "photo.on.rectangle.angled")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundColor(AppTheme.accent)
                                .frame(width: 36, height: 36)
                                .background(AppTheme.surfaceElevated)
                                .clipShape(Circle())
                        }

                        Button {
                            showFileImporter = true
                        } label: {
                            Image(systemName: "paperclip")
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundColor(AppTheme.accent)
                                .frame(width: 36, height: 36)
                                .background(AppTheme.surfaceElevated)
                                .clipShape(Circle())
                        }

                        TextField("Nhắn sai vặt hoặc gửi ảnh/file...", text: $inputText, axis: .vertical)
                            .lineLimit(1...4)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 9)
                            .background(AppTheme.surfaceElevated)
                            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                            .foregroundColor(.white)

                        Button {
                            sendCurrentMessage()
                        } label: {
                            Image(systemName: "arrow.up")
                                .font(.system(size: 16, weight: .bold))
                                .foregroundColor(.black)
                                .frame(width: 38, height: 38)
                                .background(canSend ? AppTheme.accent : AppTheme.textSecondary.opacity(0.4))
                                .clipShape(Circle())
                        }
                        .disabled(!canSend)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 10)
                    .background(AppTheme.surface)
                }
            }
            .navigationTitle("Sai vặt")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        store.chatMessages = [
                            ChatMessage(isUser: false, text: "Mới tinh rồi đó bạn ơi! Quăng việc, quăng file Excel hay ảnh ý tưởng vào đây để mình xử lý nào.")
                        ]
                    } label: {
                        Image(systemName: "arrow.counterclockwise")
                            .foregroundColor(AppTheme.textSecondary)
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    TopBarButtons(showSearch: $showSearch, showSettings: $showSettings)
                }
            }
            .fileImporter(
                isPresented: $showFileImporter,
                allowedContentTypes: [.item],
                allowsMultipleSelection: false
            ) { result in
                if case .success(let urls) = result, let url = urls.first {
                    isLoadingAttachment = true
                    Task {
                        let att = FileImportHelper.loadFileAttachment(from: url)
                        await MainActor.run {
                            if let att = att {
                                pendingAttachments.append(att)
                            }
                            isLoadingAttachment = false
                        }
                    }
                }
            }
            .onChange(of: selectedPhotoItems) { newItems in
                guard !newItems.isEmpty else { return }
                isLoadingAttachment = true
                Task {
                    for item in newItems {
                        let isVideo = item.supportedContentTypes.contains { $0.conforms(to: .movie) || $0.conforms(to: .video) }
                        if let rawData = try? await item.loadTransferable(type: Data.self) {
                            if isVideo {
                                let saved = MediaStorageManager.shared.saveVideoData(rawData, fileExtension: "mov")
                                let b64 = rawData.count <= 6 * 1024 * 1024 ? rawData.base64EncodedString() : nil
                                let att = ChatAttachment(
                                    displayName: "Video_\(Int.random(in: 100...999)).mov",
                                    mimeType: "video/quicktime",
                                    isVideo: true,
                                    savedMedia: saved,
                                    inlineDataBase64: b64
                                )
                                await MainActor.run { pendingAttachments.append(att) }
                            } else {
                                let saved = MediaStorageManager.shared.saveImageData(rawData)
                                var compressed = rawData
                                if let uiImg = UIImage(data: rawData), let jpg = uiImg.jpegData(compressionQuality: 0.7) {
                                    compressed = jpg
                                }
                                let att = ChatAttachment(
                                    displayName: "Ảnh_\(Int.random(in: 100...999)).jpg",
                                    mimeType: "image/jpeg",
                                    isImage: true,
                                    savedMedia: saved,
                                    inlineDataBase64: compressed.base64EncodedString()
                                )
                                await MainActor.run { pendingAttachments.append(att) }
                            }
                        }
                    }
                    await MainActor.run {
                        selectedPhotoItems = []
                        isLoadingAttachment = false
                    }
                }
            }
        }
    }

    private func messageBubble(_ msg: ChatMessage) -> some View {
        HStack {
            if msg.isUser { Spacer(minLength: 44) }

            VStack(alignment: msg.isUser ? .trailing : .leading, spacing: 6) {
                if let attSummary = msg.attachmentSummary {
                    Label(attSummary, systemImage: "paperclip")
                        .font(.caption2.weight(.semibold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(AppTheme.surfaceElevated)
                        .clipShape(Capsule())
                }

                if !msg.text.isEmpty {
                    Text(msg.text)
                        .font(.subheadline)
                        .foregroundColor(msg.isUser ? .black : .white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(msg.isUser ? AppTheme.accent : AppTheme.surfaceElevated)
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                }

                if let summary = msg.actionSummary {
                    Label(summary, systemImage: "checkmark.circle.fill")
                        .font(.caption2.weight(.semibold))
                        .foregroundColor(AppTheme.accent)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(AppTheme.accentMuted)
                        .clipShape(Capsule())
                }
            }

            if !msg.isUser { Spacer(minLength: 44) }
        }
        .padding(.horizontal, 14)
    }

    private func sendCurrentMessage() {
        let trimmed = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        let currentAtts = pendingAttachments
        guard (!trimmed.isEmpty || !currentAtts.isEmpty), !isSending else { return }

        let attNames = currentAtts.isEmpty ? nil : currentAtts.map { $0.displayName }.joined(separator: ", ")
        inputText = ""
        pendingAttachments = []

        store.chatMessages.append(ChatMessage(
            isUser: true,
            text: trimmed.isEmpty ? "(Đã gửi tệp đính kèm)" : trimmed,
            attachmentSummary: attNames
        ))
        isSending = true

        let apiKey = security.getGeminiAPIKey()
        Task {
            let reply = await AssistantService.shared.handleUserMessage(
                trimmed,
                attachments: currentAtts,
                apiKey: apiKey,
                store: store
            )
            store.chatMessages.append(reply)
            isSending = false
        }
    }
}
