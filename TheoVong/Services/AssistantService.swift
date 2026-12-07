import Foundation

struct AssistantActionResponse: Codable {
    var reply: String
    var actions: [AssistantAction]?
}

struct AssistantAction: Codable {
    var type: String // add_schedule, delete_schedule, complete_schedule, add_plan, delete_plan, add_video_idea, delete_video_idea, add_social_account, update_profile
    var title: String?
    var note: String?
    var isoDate: String?
    var category: String?
    var reminderEnabled: Bool?
    var repeatRule: String? // "Không lặp" | "Hàng ngày" | "Hàng tuần" | "Hàng năm"
    var planType: String? // "plan" or "note"
    var checklist: [String]?
    var hook: String?
    var script: String?
    var platform: String?
    var status: String?
    var referenceURL: String?
    var displayName: String?
    var username: String?
    var profileURL: String?
    var loginMethod: String? // "Email" | "Số điện thoại" | "MXH khác"
    var emailOrPhone: String?
    var linkedProvider: String?
    var linkedAccountName: String?
    // Profile fields
    var profileName: String?
    var profileAge: String?
    var profileJob: String?
    var profileLocation: String?
    var profileRelationship: String?
    var profileStyleNote: String?
}

@MainActor
final class AssistantService {
    static let shared = AssistantService()
    private init() {}

    static let availableModels = [
        "gemini-3.5-flash-lite",
        "gemini-3.6-flash"
    ]

    var selectedModel: String {
        get { UserDefaults.standard.string(forKey: "tv_gemini_model") ?? "gemini-3.5-flash-lite" }
        set { UserDefaults.standard.set(newValue, forKey: "tv_gemini_model") }
    }

    func handleUserMessage(
        _ text: String,
        attachments: [ChatAttachment] = [],
        apiKey: String,
        store: DataStore
    ) async -> ChatMessage {
        let trimmedKey = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)

        if !trimmedKey.isEmpty {
            do {
                let parsed = try await callGemini(userText: text, attachments: attachments, apiKey: trimmedKey, store: store)
                let summary = executeActions(parsed.actions ?? [], attachments: attachments, on: store)
                return ChatMessage(isUser: false, text: parsed.reply, actionSummary: summary)
            } catch {
                let offlineResult = handleOffline(text: text, attachments: attachments, store: store)
                let note = "\n\n(Chế độ dự phòng offline — lỗi kết nối AI: \(error.localizedDescription))"
                return ChatMessage(
                    isUser: false,
                    text: offlineResult.text + note,
                    actionSummary: offlineResult.actionSummary
                )
            }
        } else {
            return handleOffline(text: text, attachments: attachments, store: store)
        }
    }

    // MARK: - Build Live App Data Context (Never includes passwords or private credentials)
    private func buildDataContext(store: DataStore) -> String {
        let fmt = DateFormatter()
        fmt.locale = Locale(identifier: "vi_VN")
        fmt.dateFormat = "EEEE dd/MM/yyyy HH:mm"

        let scheduleLines: String
        if store.schedules.isEmpty {
            scheduleLines = "(Chưa có lịch trình nào)"
        } else {
            scheduleLines = store.schedules.prefix(40).map { item in
                let status = item.isCompleted ? "[Đã xong]" : "[Chưa xong]"
                let notePart = item.note.isEmpty ? "" : " — \(item.note)"
                return "- \(fmt.string(from: item.date)) | \(status) \(item.title) (\(item.category))\(notePart)"
            }.joined(separator: "\n")
        }

        let planLines: String
        if store.plans.isEmpty {
            planLines = "(Chưa có kế hoạch/ghi chú nào)"
        } else {
            planLines = store.plans.prefix(20).map { p in
                let undone = p.checklist.filter { !$0.isDone }.map { $0.title }
                let taskInfo = undone.isEmpty ? "" : " | Việc chưa xong: \(undone.joined(separator: ", "))"
                return "- [\(p.type.rawValue)] \(p.title)\(taskInfo)"
            }.joined(separator: "\n")
        }

        let videoLines: String
        if store.videoIdeas.isEmpty {
            videoLines = "(Chưa có ý tưởng video nào)"
        } else {
            videoLines = store.videoIdeas.prefix(25).map { v in
                "- [\(v.platform.rawValue) • \(v.status.rawValue)] \(v.title)"
            }.joined(separator: "\n")
        }

        let socialLines: String
        if store.socialAccounts.isEmpty {
            socialLines = "(Chưa có tài khoản MXH nào)"
        } else {
            socialLines = store.socialAccounts.prefix(20).map { a in
                "- \(a.platform.rawValue): \(a.displayName) (\(a.username))"
            }.joined(separator: "\n")
        }

        return """
        DỮ LIỆU THẬT HIỆN CÓ TRONG APP (dùng để tra cứu và trả lời khi người dùng hỏi):
        [LỊCH TRÌNH]:
        \(scheduleLines)

        [KẾ HOẠCH & GHI CHÚ]:
        \(planLines)

        [Ý TƯỞNG VIDEO]:
        \(videoLines)

        [CÁC KÊNH MXH]:
        \(socialLines)
        """
    }

    // MARK: - Gemini Multimodal REST API
    private func callGemini(
        userText: String,
        attachments: [ChatAttachment],
        apiKey: String,
        store: DataStore
    ) async throws -> AssistantActionResponse {
        let model = selectedModel
        guard let url = URL(string: "https://generativelanguage.googleapis.com/v1beta/models/\(model):generateContent?key=\(apiKey)") else {
            throw URLError(.badURL)
        }

        let isoFormatter = ISO8601DateFormatter()
        isoFormatter.timeZone = TimeZone.current
        let nowString = isoFormatter.string(from: Date())

        let p = store.userProfile
        let dateFmt = DateFormatter()
        dateFmt.dateFormat = "dd/MM"
        let partnerDetails = p.hasPartner
            ? "\n- Người ấy: \(p.partnerName.isEmpty ? "(chưa ghi tên)" : p.partnerName)"
                + (p.hasAnniversary ? " | Ngày kỷ niệm: \(dateFmt.string(from: p.anniversaryDate))" : "")
                + (p.hasPartnerBirthday ? " | Sinh nhật người ấy: \(dateFmt.string(from: p.partnerBirthday))" : "")
            : ""

        let profileBlock = """
        Hồ sơ cá nhân của chủ nhân:
        - Tên / Biệt danh: \(p.name.isEmpty ? "(chưa khai báo)" : p.name)
        - Tuổi: \(p.age.isEmpty ? "(chưa khai báo)" : p.age)
        - Công việc: \(p.job.isEmpty ? "(chưa khai báo)" : p.job)
        - Khu vực: \(p.location.isEmpty ? "(chưa khai báo)" : p.location)
        - Tình trạng quan hệ: \(p.relationshipStatus.isEmpty ? "(chưa khai báo)" : p.relationshipStatus)\(partnerDetails)
        - Ghi chú cá nhân để học phong cách: \(p.styleNote.isEmpty ? "(học theo cách nói chuyện trong lịch sử chat)" : p.styleNote)
        """

        let dataContext = buildDataContext(store: store)

        let systemPrompt = """
        Bạn tên là "Sai vặt" — trợ lý cá nhân kiêm Marketeer / Content Strategist trong ứng dụng iOS "Theo Vong".

        TÍNH CÁCH & QUY TẮC CỐT LÕI (BẮT BUỘC TUÂN THỦ 100%):
        - TUYỆT ĐỐI KHÔNG BỊA ĐẶT: Chỉ nhắc tới lịch trình, kế hoạch, ý tưởng Media, kênh MXH có thật trong DỮ LIỆU THẬT bên dưới. Nếu mục nào trống, phải nói thẳng là đang trống.
        - CẤM KHEN THẢO MAI & CẤM DÀI DÒNG: Trả lời ngắn gọn (tối đa 3-4 câu), thực tế như một Marketeer thực chiến nói chuyện với bạn thân. Cấm khen sáo rỗng kiểu "quá slay", "10 điểm không có nhưng", "cuốn đét".
        - Khi đánh giá ý tưởng: chỉ thẳng điểm yếu / độ bão hòa / rủi ro flop trước, rồi gợi ý 1-2 hướng sửa cụ thể. Nếu thiếu thông tin thì hỏi lại chứ không đoán bừa.
        - Hiểu slang Gen Z/Gen A khi người dùng dùng, nhưng trả lời tự nhiên, dí dỏm vừa phải — không cố nhồi nhét slang.
        - KHÔNG tự bịa giờ/địa điểm khi người dùng đặt lịch thiếu thông tin: để "actions": [] và hỏi lại ngắn gọn trước khi lưu.
        - Lưu ý: Mục lưu ý tưởng ảnh/video trong app tên là "Media".

        QUY TẮC PHÂN LOẠI 4 NHÓM Ý ĐỊNH (CỰC KỲ QUAN TRỌNG):
        1. NHÓM HỎI / XEM DỮ LIỆU ("cho xem lịch tuần tới", "hôm nay bận gì không", "còn việc gì chưa làm", "có ý tưởng nào chưa quay"):
           -> Đọc trực tiếp từ phần DỮ LIỆU THẬT bên dưới, lọc đúng khoảng thời gian / mục người dùng hỏi và liệt kê rõ ràng trong "reply".
           -> TUYỆT ĐỐI để "actions": [] (KHÔNG được tạo mục mới khi người dùng chỉ đang hỏi/xem!).
        2. NHÓM THÊM / LƯU / ĐỒNG BỘ ("nhắc mình...", "đặt lịch...", "lưu ý tưởng...", "ném vào ý tưởng", "tạo plan...", "đồng bộ file vào lịch"):
           -> Trả về các action tạo mới tương ứng trong "actions".
        3. NHÓM XÓA / CẬP NHẬT ("xóa lịch...", "đổi tình trạng quan hệ...", "đánh dấu xong lịch..."):
           -> Bạn CÓ ĐỦ QUYỀN xóa và sửa! Trả về "delete_schedule", "delete_plan", "delete_video_idea", "complete_schedule", hoặc "update_profile" trong "actions".
        4. NHÓM TRÒ CHUYỆN / TƯ VẤN / CHẤM ĐIỂM Ý TƯỞNG:
           -> TUYỆT ĐỐI để "actions": []. Chỉ trò chuyện, góp ý đúng chất Marketeer bạn thân.

        ĐỊNH DẠNG ĐẦU RA (Bắt buộc JSON hợp lệ, không bọc ```json):
        {
          "reply": "Câu trả lời tự nhiên bằng tiếng Việt",
          "actions": [
            {
              "type": "add_schedule" | "delete_schedule" | "complete_schedule" | "add_plan" | "delete_plan" | "add_video_idea" | "delete_video_idea" | "add_social_account" | "update_profile",
              "title": "Tiêu đề ngắn gọn (hoặc từ khóa tiêu đề lịch cần đánh dấu xong)",
              "note": "Ghi chú thêm",
              "isoDate": "ISO8601 có múi giờ địa phương, ví dụ 2026-12-08T20:00:00+07:00",
              "category": "Cá nhân | Công việc | Nội dung | Kỷ niệm | Sinh nhật",
              "reminderEnabled": true,
              "repeatRule": "Không lặp" | "Hàng ngày" | "Hàng tuần" | "Hàng năm",
              "planType": "plan" | "note",
              "checklist": ["Việc 1", "Việc 2"],
              "hook": "Câu hook mở đầu 3 giây",
              "script": "Kịch bản tóm tắt",
              "platform": "TikTok" | "Instagram" | "YouTube" | "Facebook" | "Threads" | "X / Twitter" | "Khác",
              "status": "Ý tưởng" | "Đang viết" | "Đã quay" | "Đã đăng",
              "referenceURL": "https://...",
              "displayName": "Tên kênh",
              "username": "@username",
              "profileURL": "https://...",
              "loginMethod": "Email" | "Số điện thoại" | "MXH khác",
              "emailOrPhone": "email hoặc sđt",
              "linkedProvider": "Google" | "Facebook" | "Apple ID" | "TikTok" | "X / Twitter" | "Khác",
              "linkedAccountName": "tên tài khoản liên kết",
              "profileName": "...",
              "profileAge": "...",
              "profileJob": "...",
              "profileLocation": "...",
              "profileRelationship": "...",
              "profileStyleNote": "..."
            }
          ]
        }

        Thời gian hiện tại: \(nowString)
        \(profileBlock)

        \(dataContext)
        """

        var contents: [[String: Any]] = []
        let history = store.chatMessages.dropLast().suffix(8)
        for msg in history {
            contents.append([
                "role": msg.isUser ? "user" : "model",
                "parts": [["text": msg.text]]
            ])
        }

        var currentParts: [[String: Any]] = []
        var combinedText = userText
        for att in attachments {
            if let extracted = att.extractedText, !extracted.isEmpty {
                combinedText += "\n\n[Nội dung tệp đính kèm: \(att.displayName)]\n\(extracted)"
            }
            if let b64 = att.inlineDataBase64 {
                currentParts.append([
                    "inlineData": [
                        "mimeType": att.mimeType,
                        "data": b64
                    ]
                ])
            }
        }
        currentParts.insert(["text": combinedText.isEmpty ? "Hãy xem tệp đính kèm này và xử lý giúp mình." : combinedText], at: 0)
        contents.append([
            "role": "user",
            "parts": currentParts
        ])

        let body: [String: Any] = [
            "systemInstruction": [
                "parts": [["text": systemPrompt]]
            ],
            "contents": contents,
            "generationConfig": [
                "responseMimeType": "application/json"
            ]
        ]

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 35
        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)
        if let httpResp = response as? HTTPURLResponse, !(200...299).contains(httpResp.statusCode) {
            throw NSError(domain: "GeminiAPI", code: httpResp.statusCode, userInfo: [NSLocalizedDescriptionKey: "Mã lỗi \(httpResp.statusCode). Kiểm tra lại API Key hoặc kích thước tệp."])
        }

        guard let root = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let candidates = root["candidates"] as? [[String: Any]],
              let first = candidates.first,
              let content = first["content"] as? [String: Any],
              let parts = content["parts"] as? [[String: Any]],
              let rawText = parts.first?["text"] as? String else {
            throw NSError(domain: "GeminiAPI", code: -1, userInfo: [NSLocalizedDescriptionKey: "Không đọc được phản hồi từ AI"])
        }

        let cleaned = rawText
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "```json", with: "")
            .replacingOccurrences(of: "```", with: "")
            .trimmingCharacters(in: .whitespacesAndNewlines)

        guard let jsonData = cleaned.data(using: .utf8) else {
            return AssistantActionResponse(reply: rawText, actions: [])
        }

        return try JSONDecoder().decode(AssistantActionResponse.self, from: jsonData)
    }

    // MARK: - Execute Actions on DataStore
    private func executeActions(_ actions: [AssistantAction], attachments: [ChatAttachment], on store: DataStore) -> String? {
        guard !actions.isEmpty else { return nil }
        var logs: [String] = []
        var scheduleCount = 0
        let savedMedias = attachments.compactMap { $0.savedMedia }

        let isoFormatter = ISO8601DateFormatter()
        isoFormatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        let isoFallback = ISO8601DateFormatter()

        for action in actions {
            switch action.type {
            case "add_schedule":
                let title = action.title?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "Lịch trình mới"
                let date: Date
                if let dateStr = action.isoDate,
                   let parsed = isoFormatter.date(from: dateStr) ?? isoFallback.date(from: dateStr) {
                    date = parsed
                } else {
                    date = Date().addingTimeInterval(3600)
                }
                let repeatVal = RepeatRule(rawValue: action.repeatRule ?? "") ?? .none
                let item = ScheduleItem(
                    title: title,
                    note: action.note ?? "",
                    date: date,
                    isCompleted: false,
                    reminderEnabled: action.reminderEnabled ?? true,
                    repeatRule: repeatVal,
                    category: action.category ?? "Cá nhân"
                )
                store.addSchedule(item)
                scheduleCount += 1

            case "delete_schedule":
                if let key = action.title?.lowercased(), !key.isEmpty,
                   let found = store.schedules.first(where: { $0.title.lowercased().contains(key) }) {
                    store.deleteSchedule(found)
                    logs.append("Đã xóa lịch: \(found.title)")
                }

            case "delete_plan":
                if let key = action.title?.lowercased(), !key.isEmpty,
                   let found = store.plans.first(where: { $0.title.lowercased().contains(key) }) {
                    store.deletePlan(found)
                    logs.append("Đã xóa kế hoạch: \(found.title)")
                }

            case "delete_video_idea":
                if let key = action.title?.lowercased(), !key.isEmpty,
                   let found = store.videoIdeas.first(where: { $0.title.lowercased().contains(key) }) {
                    store.deleteVideoIdea(found)
                    logs.append("Đã xóa Media: \(found.title)")
                }

            case "complete_schedule":
                if let key = action.title?.lowercased(), !key.isEmpty,
                   var found = store.schedules.first(where: { $0.title.lowercased().contains(key) && !$0.isCompleted }) {
                    found.isCompleted = true
                    store.updateSchedule(found)
                    logs.append("Đã đánh dấu xong: \(found.title)")
                }

            case "add_plan":
                let title = action.title?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "Kế hoạch mới"
                let items = (action.checklist ?? []).map { ChecklistItem(title: $0) }
                let type: PlanType = (action.planType == "note" && items.isEmpty) ? .note : .plan
                let plan = PlanNote(
                    title: title,
                    content: action.note ?? "",
                    type: type,
                    checklist: items
                )
                store.addPlan(plan)
                logs.append("Đã tạo \(type.rawValue.lowercased()): \(title)")

            case "add_video_idea":
                let title = action.title?.trimmingCharacters(in: .whitespacesAndNewlines) ?? "Ý tưởng video mới"
                let platform = SocialPlatform(rawValue: action.platform ?? "") ?? .tiktok
                let status = VideoStatus(rawValue: action.status ?? "") ?? .idea
                let idea = VideoIdea(
                    title: title,
                    hook: action.hook ?? "",
                    script: action.script ?? (action.note ?? ""),
                    platform: platform,
                    status: status,
                    referenceURL: action.referenceURL ?? "",
                    attachments: savedMedias
                )
                store.addVideoIdea(idea)
                let mediaNote = savedMedias.isEmpty ? "" : " (kèm \(savedMedias.count) ảnh/video)"
                logs.append("Đã lưu ý tưởng \(platform.rawValue): \(title)\(mediaNote)")

            case "add_social_account":
                let platform = SocialPlatform(rawValue: action.platform ?? "") ?? .tiktok
                let name = action.displayName ?? action.title ?? platform.rawValue
                let method = LoginMethod(rawValue: action.loginMethod ?? "") ?? .email
                let provider = LinkedAuthProvider(rawValue: action.linkedProvider ?? "") ?? .google
                let account = SocialAccount(
                    platform: platform,
                    displayName: name,
                    username: action.username ?? "",
                    profileURL: action.profileURL ?? "",
                    loginMethod: method,
                    emailOrPhone: action.emailOrPhone ?? "",
                    linkedProvider: provider,
                    linkedAccountName: action.linkedAccountName ?? "",
                    note: action.note ?? ""
                )
                store.addSocialAccount(account)
                logs.append("Đã lưu tài khoản \(platform.rawValue): \(name)")

            case "update_profile":
                var updated = store.userProfile
                if let v = action.profileName, !v.isEmpty { updated.name = v }
                if let v = action.profileAge, !v.isEmpty { updated.age = v }
                if let v = action.profileJob, !v.isEmpty { updated.job = v }
                if let v = action.profileLocation, !v.isEmpty { updated.location = v }
                if let v = action.profileRelationship, !v.isEmpty { updated.relationshipStatus = v }
                if let v = action.profileStyleNote, !v.isEmpty { updated.styleNote = v }
                store.userProfile = updated
                store.save()
                logs.append("Đã cập nhật Thông tin cá nhân")

            default:
                break
            }
        }

        if scheduleCount > 0 {
            logs.insert("Đã thêm \(scheduleCount) lịch trình + nhắc nhở", at: 0)
        }
        return logs.isEmpty ? nil : logs.joined(separator: " • ")
    }

    // MARK: - Smart Offline Parser (Strict 4-Intent Priority: Read -> Attach -> Update -> Create -> Chat)
    private func handleOffline(text: String, attachments: [ChatAttachment], store: DataStore) -> ChatMessage {
        let lower = text.lowercased()
        let savedMedias = attachments.compactMap { $0.savedMedia }

        // 1. INTENT: READ / QUERY (Never creates new items!)
        let isQuery = lower.contains("xem") || lower.contains("bận gì") || lower.contains("ban gi") ||
            lower.contains("có lịch") || lower.contains("co lich") || lower.contains("có gì") ||
            lower.contains("liệt kê") || lower.contains("kiểm tra") || lower.contains("còn việc") ||
            lower.contains("bao nhiêu") || lower.hasSuffix("?")

        if isQuery && attachments.isEmpty {
            // Query schedules
            if lower.contains("lịch") || lower.contains("lich") || lower.contains("bận") || lower.contains("tuần") || lower.contains("hôm nay") || lower.contains("ngày mai") {
                return answerScheduleQuery(lower: lower, store: store)
            }
            // Query plans
            if lower.contains("kế hoạch") || lower.contains("plan") || lower.contains("việc") {
                if store.plans.isEmpty {
                    return ChatMessage(isUser: false, text: "Hiện tại bạn chưa có kế hoạch nào cả — rảnh rỗi quá ha!")
                }
                let lines = store.plans.prefix(6).map { p in
                    let left = p.checklist.filter { !$0.isDone }.count
                    return "• \(p.title)\(left > 0 ? " (còn \(left) việc chưa xong)" : "")"
                }.joined(separator: "\n")
                return ChatMessage(isUser: false, text: "Danh sách kế hoạch đang có của bạn đây:\n\(lines)")
            }
            // Query video ideas
            if lower.contains("ý tưởng") || lower.contains("video") {
                if lower.contains("ổn không") || lower.contains("on khong") {
                    return ChatMessage(isUser: false, text: "Chế độ offline chưa soi kỹ kịch bản được, nhưng nguyên tắc dân Marketing là: 3 giây đầu phải có hook gây tò mò, đánh thẳng nỗi đau người xem. Dán Gemini API Key vào Cài đặt để mình chém chi tiết cho nhé!")
                }
                if store.videoIdeas.isEmpty {
                    return ChatMessage(isUser: false, text: "Kho ý tưởng video đang trống trơn nha bạn ơi, lên kèo nghĩ content đi!")
                }
                let lines = store.videoIdeas.prefix(6).map { "• [\($0.platform.rawValue) - \($0.status.rawValue)] \($0.title)" }.joined(separator: "\n")
                return ChatMessage(isUser: false, text: "Kho ý tưởng video của bạn hiện có \(store.videoIdeas.count) mục:\n\(lines)")
            }
            // Query socials
            if lower.contains("mxh") || lower.contains("tài khoản") || lower.contains("kênh") {
                if store.socialAccounts.isEmpty {
                    return ChatMessage(isUser: false, text: "Bạn chưa lưu tài khoản MXH nào trong app hết.")
                }
                let lines = store.socialAccounts.map { "• \($0.platform.rawValue): \($0.displayName) (\($0.username))" }.joined(separator: "\n")
                return ChatMessage(isUser: false, text: "Các kênh MXH bạn đang quản lý:\n\(lines)")
            }
        }

        // 2. INTENT: ATTACHMENTS (Photo/Video -> Video Idea, File -> Schedule)
        if !savedMedias.isEmpty && (lower.contains("ý tưởng") || lower.contains("ném") || lower.contains("lưu") || lower.contains("video")) {
            let platform: SocialPlatform = lower.contains("instagram") || lower.contains("ig") ? .instagram : (lower.contains("youtube") ? .youtube : .tiktok)
            let cleanTitle = cleanPrefix(text, prefixes: ["ném vào ý tưởng", "lưu ý tưởng", "ý tưởng"])
            let finalTitle = cleanTitle.isEmpty ? "Ý tưởng mới từ tệp đính kèm" : cleanTitle
            let idea = VideoIdea(title: finalTitle, platform: platform, status: .idea, attachments: savedMedias)
            store.addVideoIdea(idea)
            return ChatMessage(
                isUser: false,
                text: "Chốt đơn! Mình đã ném \"\(finalTitle)\" kèm \(savedMedias.count) ảnh/video vào mục Ý tưởng Video rồi nhé.",
                actionSummary: "Đã lưu ý tưởng \(platform.rawValue)"
            )
        }

        if let fileAtt = attachments.first(where: { $0.extractedText != nil }), (lower.contains("lịch") || lower.contains("đồng bộ")) {
            let lines = (fileAtt.extractedText ?? "")
                .components(separatedBy: .newlines)
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                .filter { !$0.isEmpty && !$0.hasPrefix("---") }
            var added = 0
            for (idx, line) in lines.prefix(10).enumerated() {
                let item = ScheduleItem(
                    title: String(line.prefix(80)),
                    note: "Đồng bộ từ \(fileAtt.displayName)",
                    date: Date().addingTimeInterval(TimeInterval((idx + 1) * 3600)),
                    reminderEnabled: true
                )
                store.addSchedule(item)
                added += 1
            }
            return ChatMessage(
                isUser: false,
                text: "Xong! Đã đồng bộ \(added) dòng từ \(fileAtt.displayName) vào mục Lịch trình.",
                actionSummary: "Đã đồng bộ \(added) lịch từ tệp"
            )
        }

        // 3. INTENT: UPDATE PROFILE
        if lower.contains("tình trạng") || lower.contains("có người yêu") || lower.contains("độc thân") {
            var p = store.userProfile
            p.relationshipStatus = lower.contains("độc thân") ? "Độc thân" : (lower.contains("người yêu") ? "Đang hẹn hò" : text)
            store.userProfile = p
            store.save()
            return ChatMessage(
                isUser: false,
                text: "Ok bạn ơi, mình đã cập nhật tình trạng quan hệ thành \"\(p.relationshipStatus)\" trong Cài đặt rồi nhé!",
                actionSummary: "Đã cập nhật Thông tin cá nhân"
            )
        }

        // 4. INTENT: EXPLICIT CREATE ONLY (Requires clear creation verbs!)
        let wantsAddSchedule = lower.contains("nhắc") || lower.contains("đặt lịch") || lower.contains("thêm lịch") || lower.contains("tạo lịch") || lower.contains("hẹn ") || extractHourMinute(from: lower) != nil
        if wantsAddSchedule {
            let date = parseVietnameseDate(from: lower)
            let cleanTitle = cleanPrefix(text, prefixes: ["nhắc mình", "nhắc tôi", "thêm lịch", "đặt lịch", "tạo lịch"])
            let item = ScheduleItem(title: cleanTitle.isEmpty ? text : cleanTitle, date: date, reminderEnabled: true)
            store.addSchedule(item)
            let fmt = DateFormatter()
            fmt.dateFormat = "HH:mm dd/MM"
            return ChatMessage(
                isUser: false,
                text: "Nhận kèo! Đã hẹn \"\(item.title)\" lúc \(fmt.string(from: date)) kèm chuông báo iPhone luôn rồi.",
                actionSummary: "Đã thêm lịch (\(fmt.string(from: date)))"
            )
        }

        let wantsAddVideo = lower.contains("lưu ý tưởng") || lower.contains("thêm ý tưởng") || lower.contains("ném vào ý tưởng") || lower.contains("tạo ý tưởng")
        if wantsAddVideo {
            let platform: SocialPlatform = lower.contains("instagram") || lower.contains("ig") ? .instagram : (lower.contains("youtube") ? .youtube : .tiktok)
            let cleanTitle = cleanPrefix(text, prefixes: ["lưu ý tưởng video", "lưu ý tưởng", "thêm ý tưởng", "tạo ý tưởng", "ném vào ý tưởng"])
            let idea = VideoIdea(title: cleanTitle.isEmpty ? text : cleanTitle, platform: platform, status: .idea)
            store.addVideoIdea(idea)
            return ChatMessage(
                isUser: false,
                text: "Đã ghim ý tưởng \"\(idea.title)\" vào mục Video (\(platform.rawValue)) rồi nhé!",
                actionSummary: "Đã lưu ý tưởng \(platform.rawValue)"
            )
        }

        let wantsAddPlan = lower.contains("tạo plan") || lower.contains("tạo kế hoạch") || lower.contains("thêm kế hoạch") || lower.contains("tạo ghi chú")
        if wantsAddPlan {
            let parts = text.components(separatedBy: "gồm")
            let titleRaw = cleanPrefix(parts.first ?? text, prefixes: ["tạo plan", "tạo kế hoạch", "thêm kế hoạch", "tạo ghi chú"])
            var checklist: [ChecklistItem] = []
            if parts.count > 1 {
                checklist = parts[1]
                    .components(separatedBy: CharacterSet(charactersIn: ",;\n"))
                    .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                    .filter { !$0.isEmpty }
                    .map { ChecklistItem(title: $0) }
            }
            let plan = PlanNote(title: titleRaw.isEmpty ? "Kế hoạch mới" : titleRaw, content: checklist.isEmpty ? text : "", type: .plan, checklist: checklist)
            store.addPlan(plan)
            return ChatMessage(
                isUser: false,
                text: "Đã lên plan \"\(plan.title)\"\(checklist.isEmpty ? "" : " với \(checklist.count) đầu việc"). Nhớ làm nha!",
                actionSummary: "Đã tạo kế hoạch"
            )
        }

        // 5. DEFAULT: CONVERSATIONAL (NEVER creates junk items!)
        return ChatMessage(
            isUser: false,
            text: "Nghe đây bạn ơi! Mình đang ở chế độ offline nên chỉ xử lý được tra cứu lịch/kế hoạch và các lệnh cơ bản. Dán Gemini API Key miễn phí vào mục Cài đặt để mình bật full công lực Marketeer chém gió + đọc file/ảnh chuẩn chỉ nhé!"
        )
    }

    private func answerScheduleQuery(lower: String, store: DataStore) -> ChatMessage {
        let cal = Calendar.current
        let now = Date()
        let startOfToday = cal.startOfDay(for: now)

        let rangeLabel: String
        let filtered: [ScheduleItem]

        if lower.contains("hôm nay") || lower.contains("hom nay") {
            rangeLabel = "hôm nay"
            filtered = store.schedules.filter { cal.isDate($0.date, inSameDayAs: now) }
        } else if lower.contains("ngày mai") || lower.contains("ngay mai") {
            let tomorrow = cal.date(byAdding: .day, value: 1, to: startOfToday) ?? now
            rangeLabel = "ngày mai"
            filtered = store.schedules.filter { cal.isDate($0.date, inSameDayAs: tomorrow) }
        } else {
            // Default: next 7 days ("tuần tới" / "tuần này")
            let end = cal.date(byAdding: .day, value: 8, to: startOfToday) ?? now
            rangeLabel = lower.contains("tuần tới") ? "tuần tới" : "7 ngày tới"
            filtered = store.schedules.filter { $0.date >= startOfToday && $0.date < end }
        }

        if filtered.isEmpty {
            return ChatMessage(
                isUser: false,
                text: "Check kỹ rồi nha: \(rangeLabel.capitalized) lịch trống trơn, không có kèo nào bận hết! Rảnh thế này tranh thủ lên kịch bản video đi bạn ơi."
            )
        }

        let fmt = DateFormatter()
        fmt.locale = Locale(identifier: "vi_VN")
        fmt.dateFormat = "EEE dd/MM • HH:mm"

        let listText = filtered.map { item in
            let tick = item.isCompleted ? "✅" : "•"
            return "\(tick) \(fmt.string(from: item.date)) — \(item.title)"
        }.joined(separator: "\n")

        return ChatMessage(
            isUser: false,
            text: "Lịch \(rangeLabel) của bạn có \(filtered.count) đầu việc đây:\n\(listText)"
        )
    }

    private func cleanPrefix(_ text: String, prefixes: [String]) -> String {
        var result = text.trimmingCharacters(in: .whitespacesAndNewlines)
        for prefix in prefixes {
            if result.lowercased().hasPrefix(prefix) {
                result = String(result.dropFirst(prefix.count))
                    .trimmingCharacters(in: CharacterSet(charactersIn: " :-–"))
                break
            }
        }
        return result
    }

    private func extractHourMinute(from text: String) -> (Int, Int)? {
        guard let regex = try? NSRegularExpression(pattern: "(\\d{1,2})\\s*(?:h|g|:)\\s*(\\d{1,2})?", options: .caseInsensitive) else { return nil }
        let range = NSRange(text.startIndex..., in: text)
        guard let match = regex.firstMatch(in: text, range: range),
              let hourRange = Range(match.range(at: 1), in: text),
              var hour = Int(text[hourRange]) else { return nil }
        var minute = 0
        if match.range(at: 2).location != NSNotFound,
           let minRange = Range(match.range(at: 2), in: text),
           let m = Int(text[minRange]) {
            minute = min(59, max(0, m))
        }
        if (text.contains("tối") || text.contains("chiều")) && hour < 12 {
            hour += 12
        }
        return (min(23, max(0, hour)), minute)
    }

    private func parseVietnameseDate(from lower: String) -> Date {
        let cal = Calendar.current
        var base = Date()
        if lower.contains("ngày kia") {
            base = cal.date(byAdding: .day, value: 2, to: base) ?? base
        } else if lower.contains("mai") {
            base = cal.date(byAdding: .day, value: 1, to: base) ?? base
        }
        if let (hour, minute) = extractHourMinute(from: lower) {
            return cal.date(bySettingHour: hour, minute: minute, second: 0, of: base) ?? base
        }
        return base.addingTimeInterval(3600)
    }
}
