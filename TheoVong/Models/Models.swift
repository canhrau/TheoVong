import Foundation

// MARK: - 1. Lịch trình cá nhân
enum RepeatRule: String, Codable, CaseIterable {
    case none = "Không lặp"
    case daily = "Hàng ngày"
    case weekly = "Hàng tuần"
    case yearly = "Hàng năm"
}

struct ScheduleItem: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var title: String
    var note: String = ""
    var date: Date
    var isCompleted: Bool = false
    var reminderEnabled: Bool = true
    var reminderMinutesBefore: Int = 15
    var repeatRule: RepeatRule = .none
    var category: String = "Cá nhân"

    enum CodingKeys: String, CodingKey {
        case id, title, note, date, isCompleted, reminderEnabled, reminderMinutesBefore, repeatRule, category
    }

    init(
        id: UUID = UUID(),
        title: String,
        note: String = "",
        date: Date,
        isCompleted: Bool = false,
        reminderEnabled: Bool = true,
        reminderMinutesBefore: Int = 15,
        repeatRule: RepeatRule = .none,
        category: String = "Cá nhân"
    ) {
        self.id = id
        self.title = title
        self.note = note
        self.date = date
        self.isCompleted = isCompleted
        self.reminderEnabled = reminderEnabled
        self.reminderMinutesBefore = reminderMinutesBefore
        self.repeatRule = repeatRule
        self.category = category
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        title = try c.decodeIfPresent(String.self, forKey: .title) ?? ""
        note = try c.decodeIfPresent(String.self, forKey: .note) ?? ""
        date = try c.decodeIfPresent(Date.self, forKey: .date) ?? Date()
        isCompleted = try c.decodeIfPresent(Bool.self, forKey: .isCompleted) ?? false
        reminderEnabled = try c.decodeIfPresent(Bool.self, forKey: .reminderEnabled) ?? true
        reminderMinutesBefore = try c.decodeIfPresent(Int.self, forKey: .reminderMinutesBefore) ?? 15
        repeatRule = try c.decodeIfPresent(RepeatRule.self, forKey: .repeatRule) ?? .none
        category = try c.decodeIfPresent(String.self, forKey: .category) ?? "Cá nhân"
    }

    func occurs(on day: Date, calendar: Calendar = .current) -> Bool {
        let startDay = calendar.startOfDay(for: date)
        let targetDay = calendar.startOfDay(for: day)
        switch repeatRule {
        case .none:
            return calendar.isDate(date, inSameDayAs: day)
        case .daily:
            return targetDay >= startDay
        case .weekly:
            return targetDay >= startDay &&
                calendar.component(.weekday, from: date) == calendar.component(.weekday, from: day)
        case .yearly:
            return calendar.component(.month, from: date) == calendar.component(.month, from: day) &&
                calendar.component(.day, from: date) == calendar.component(.day, from: day)
        }
    }
}

// MARK: - 2. Kế hoạch & Ghi chú (Plans / To-Do)
struct ChecklistItem: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var title: String
    var isDone: Bool = false
}

enum PlanType: String, Codable, CaseIterable {
    case plan = "Kế hoạch"
    case note = "Ghi chú"
}

struct PlanNote: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var title: String
    var content: String = ""
    var type: PlanType = .plan
    var checklist: [ChecklistItem] = []
    var isPinned: Bool = false
    var updatedAt: Date = Date()

    var progress: Double {
        guard !checklist.isEmpty else { return 0 }
        let done = checklist.filter { $0.isDone }.count
        return Double(done) / Double(checklist.count)
    }
}

// MARK: - 3. Ý tưởng Video
enum VideoStatus: String, Codable, CaseIterable {
    case idea = "Ý tưởng"
    case scripting = "Đang viết"
    case filmed = "Đã quay"
    case published = "Đã đăng"

    var icon: String {
        switch self {
        case .idea: return "lightbulb.fill"
        case .scripting: return "doc.text.fill"
        case .filmed: return "video.fill"
        case .published: return "checkmark.seal.fill"
        }
    }
}

enum SocialPlatform: String, Codable, CaseIterable {
    case tiktok = "TikTok"
    case instagram = "Instagram"
    case youtube = "YouTube"
    case facebook = "Facebook"
    case threads = "Threads"
    case x = "X / Twitter"
    case other = "Khác"

    var icon: String {
        switch self {
        case .tiktok: return "music.note"
        case .instagram: return "camera.fill"
        case .youtube: return "play.rectangle.fill"
        case .facebook: return "person.2.fill"
        case .threads: return "at"
        case .x: return "bubble.left.fill"
        case .other: return "globe"
        }
    }

    var defaultBaseURL: String {
        switch self {
        case .tiktok: return "https://www.tiktok.com/@"
        case .instagram: return "https://www.instagram.com/"
        case .youtube: return "https://www.youtube.com/@"
        case .facebook: return "https://www.facebook.com/"
        case .threads: return "https://www.threads.net/@"
        case .x: return "https://x.com/"
        case .other: return "https://"
        }
    }
}

struct MediaAttachment: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var filename: String
    var isVideo: Bool
}

struct VideoIdea: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var title: String
    var hook: String = ""
    var script: String = ""
    var platform: SocialPlatform = .tiktok
    var status: VideoStatus = .idea
    var referenceURL: String = ""
    var attachments: [MediaAttachment] = []
    var createdAt: Date = Date()
}

// MARK: - 4. Quản lý tài khoản MXH
enum LoginMethod: String, Codable, CaseIterable {
    case email = "Email"
    case phone = "Số điện thoại"
    case socialSSO = "MXH khác"
}

enum LinkedAuthProvider: String, Codable, CaseIterable {
    case google = "Google"
    case facebook = "Facebook"
    case apple = "Apple ID"
    case tiktok = "TikTok"
    case x = "X / Twitter"
    case other = "Khác"
}

struct SocialAccount: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var platform: SocialPlatform = .tiktok
    var displayName: String
    var username: String
    var profileURL: String
    var loginMethod: LoginMethod = .email
    var emailOrPhone: String = ""
    var linkedProvider: LinkedAuthProvider = .google
    var linkedAccountName: String = ""
    var password: String = ""
    var note: String = ""

    var resolvedURL: URL? {
        let trimmed = profileURL.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty {
            if trimmed.lowercased().hasPrefix("http://") || trimmed.lowercased().hasPrefix("https://") {
                return URL(string: trimmed)
            }
            return URL(string: "https://" + trimmed)
        }
        let cleanHandle = username.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "@", with: "")
        guard !cleanHandle.isEmpty else { return nil }
        return URL(string: platform.defaultBaseURL + cleanHandle)
    }

    var loginDisplayLabel: String {
        switch loginMethod {
        case .email: return "Email"
        case .phone: return "SĐT"
        case .socialSSO: return "Liên kết \(linkedProvider.rawValue)"
        }
    }

    var loginDisplayValue: String {
        switch loginMethod {
        case .email, .phone:
            return emailOrPhone
        case .socialSSO:
            return linkedAccountName.isEmpty ? linkedProvider.rawValue : linkedAccountName
        }
    }

    enum CodingKeys: String, CodingKey {
        case id, platform, displayName, username, profileURL, loginMethod, emailOrPhone, linkedProvider, linkedAccountName, password, note
    }

    init(
        id: UUID = UUID(),
        platform: SocialPlatform = .tiktok,
        displayName: String,
        username: String,
        profileURL: String,
        loginMethod: LoginMethod = .email,
        emailOrPhone: String = "",
        linkedProvider: LinkedAuthProvider = .google,
        linkedAccountName: String = "",
        password: String = "",
        note: String = ""
    ) {
        self.id = id
        self.platform = platform
        self.displayName = displayName
        self.username = username
        self.profileURL = profileURL
        self.loginMethod = loginMethod
        self.emailOrPhone = emailOrPhone
        self.linkedProvider = linkedProvider
        self.linkedAccountName = linkedAccountName
        self.password = password
        self.note = note
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        platform = try c.decodeIfPresent(SocialPlatform.self, forKey: .platform) ?? .tiktok
        displayName = try c.decodeIfPresent(String.self, forKey: .displayName) ?? ""
        username = try c.decodeIfPresent(String.self, forKey: .username) ?? ""
        profileURL = try c.decodeIfPresent(String.self, forKey: .profileURL) ?? ""
        loginMethod = try c.decodeIfPresent(LoginMethod.self, forKey: .loginMethod) ?? .email
        emailOrPhone = try c.decodeIfPresent(String.self, forKey: .emailOrPhone) ?? ""
        linkedProvider = try c.decodeIfPresent(LinkedAuthProvider.self, forKey: .linkedProvider) ?? .google
        linkedAccountName = try c.decodeIfPresent(String.self, forKey: .linkedAccountName) ?? ""
        password = try c.decodeIfPresent(String.self, forKey: .password) ?? ""
        note = try c.decodeIfPresent(String.self, forKey: .note) ?? ""
    }
}

// MARK: - 5. Thông tin cá nhân (Đồng bộ 2 chiều với Sai vặt)
enum RelationshipStatusOption: String, Codable, CaseIterable {
    case single = "Độc thân"
    case dating = "Đang hẹn hò / Có người yêu"
    case married = "Đã kết hôn"
    case complicated = "Phức tạp"

    var hasPartner: Bool {
        self == .dating || self == .married
    }
}

struct UserProfile: Codable, Equatable {
    var name: String = ""
    var age: String = ""
    var job: String = ""
    var location: String = ""
    var relationshipStatus: String = RelationshipStatusOption.single.rawValue
    var hasAnniversary: Bool = false
    var anniversaryDate: Date = Date()
    var hasPartnerBirthday: Bool = false
    var partnerBirthday: Date = Date()
    var partnerName: String = ""
    var styleNote: String = ""

    var hasPartner: Bool {
        let lower = relationshipStatus.lowercased()
        return lower.contains("người yêu") || lower.contains("hẹn hò") || lower.contains("kết hôn") || lower.contains("vợ") || lower.contains("chồng")
    }

    var isEmpty: Bool {
        name.isEmpty && age.isEmpty && job.isEmpty && location.isEmpty && styleNote.isEmpty
    }

    enum CodingKeys: String, CodingKey {
        case name, age, job, location, relationshipStatus, hasAnniversary, anniversaryDate, hasPartnerBirthday, partnerBirthday, partnerName, styleNote
    }

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        name = try c.decodeIfPresent(String.self, forKey: .name) ?? ""
        age = try c.decodeIfPresent(String.self, forKey: .age) ?? ""
        job = try c.decodeIfPresent(String.self, forKey: .job) ?? ""
        location = try c.decodeIfPresent(String.self, forKey: .location) ?? ""
        relationshipStatus = try c.decodeIfPresent(String.self, forKey: .relationshipStatus) ?? RelationshipStatusOption.single.rawValue
        hasAnniversary = try c.decodeIfPresent(Bool.self, forKey: .hasAnniversary) ?? false
        anniversaryDate = try c.decodeIfPresent(Date.self, forKey: .anniversaryDate) ?? Date()
        hasPartnerBirthday = try c.decodeIfPresent(Bool.self, forKey: .hasPartnerBirthday) ?? false
        partnerBirthday = try c.decodeIfPresent(Date.self, forKey: .partnerBirthday) ?? Date()
        partnerName = try c.decodeIfPresent(String.self, forKey: .partnerName) ?? ""
        styleNote = try c.decodeIfPresent(String.self, forKey: .styleNote) ?? ""
    }
}

// MARK: - 6. Đính kèm & Tin nhắn Sai vặt
struct ChatAttachment: Identifiable, Equatable {
    var id: UUID = UUID()
    var displayName: String
    var mimeType: String
    var isImage: Bool = false
    var isVideo: Bool = false
    var savedMedia: MediaAttachment? = nil
    var extractedText: String? = nil
    var inlineDataBase64: String? = nil
}

struct ChatMessage: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var isUser: Bool
    var text: String
    var attachmentSummary: String? = nil
    var actionSummary: String? = nil
    var timestamp: Date = Date()
}

// MARK: - 7. Gói dữ liệu sao lưu (Google Drive / Files)
struct AppBackupData: Codable {
    var version: Int = 2
    var exportedAt: Date = Date()
    var schedules: [ScheduleItem]
    var plans: [PlanNote]
    var videoIdeas: [VideoIdea]
    var socialAccounts: [SocialAccount]
    var userProfile: UserProfile? = nil
}
