import Foundation
import SwiftUI
import UniformTypeIdentifiers

struct BackupDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    var data: Data

    init(data: Data) {
        self.data = data
    }

    init(configuration: ReadConfiguration) throws {
        guard let fileData = configuration.file.regularFileContents else {
            throw CocoaError(.fileReadCorruptFile)
        }
        self.data = fileData
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}

@MainActor
final class DataStore: ObservableObject {
    @Published var schedules: [ScheduleItem] = []
    @Published var plans: [PlanNote] = []
    @Published var videoIdeas: [VideoIdea] = []
    @Published var socialAccounts: [SocialAccount] = []
    @Published var userProfile: UserProfile = UserProfile()
    @Published var chatMessages: [ChatMessage] = []

    private let fileName = "theovong_data.json"

    init() {
        load()
        if chatMessages.isEmpty {
            chatMessages = [
                ChatMessage(
                    isUser: false,
                    text: "Chào bạn! Mình là Sai vặt của Theo Vong. Bạn cứ nhắn tự nhiên — mình sẽ tự thêm Lịch trình (kèm thông báo iPhone), Kế hoạch, Ý tưởng Video hoặc Tài khoản MXH giúp bạn ngay lập tức.\n\nVí dụ:\n• \"8h tối nay nhắc mình quay video review\"\n• \"Lưu ý tưởng TikTok: 3 mẹo chụp ảnh tối giản\"\n• \"Tạo plan cuối tuần gồm dọn phòng, đi chợ, edit clip\""
                )
            ]
        }
    }

    private var fileURL: URL {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        return docs.appendingPathComponent(fileName)
    }

    func save() {
        let backup = AppBackupData(
            schedules: schedules,
            plans: plans,
            videoIdeas: videoIdeas,
            socialAccounts: socialAccounts,
            userProfile: userProfile
        )
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted]
        if let data = try? encoder.encode(backup) {
            try? data.write(to: fileURL, options: [.atomic, .completeFileProtection])
        }
    }

    func load() {
        guard let data = try? Data(contentsOf: fileURL) else {
            seedInitialSampleIfNeeded()
            return
        }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        if let decoded = try? decoder.decode(AppBackupData.self, from: data) {
            self.schedules = decoded.schedules
            self.plans = decoded.plans
            self.videoIdeas = decoded.videoIdeas
            self.socialAccounts = decoded.socialAccounts
            self.userProfile = decoded.userProfile ?? UserProfile()
        }
    }

    private func seedInitialSampleIfNeeded() {
        let calendar = Calendar.current
        let todayEvening = calendar.date(bySettingHour: 20, minute: 0, second: 0, of: Date()) ?? Date()
        schedules = [
            ScheduleItem(
                title: "Lên lịch nội dung tuần này",
                note: "Chọn 3 ý tưởng video ưu tiên nhất",
                date: todayEvening,
                isCompleted: false,
                reminderEnabled: false,
                category: "Công việc"
            )
        ]
        plans = [
            PlanNote(
                title: "Kế hoạch khởi động kênh cá nhân",
                content: "Mục tiêu đăng đều 3 video mỗi tuần.",
                type: .plan,
                checklist: [
                    ChecklistItem(title: "Chuẩn bị 5 ý tưởng đầu tiên", isDone: true),
                    ChecklistItem(title: "Thiết lập bio & link mạng xã hội", isDone: false),
                    ChecklistItem(title: "Quay & dựng video số 1", isDone: false)
                ],
                isPinned: true
            )
        ]
        videoIdeas = [
            VideoIdea(
                title: "Một ngày làm việc tối giản của mình",
                hook: "3 thói quen nhỏ giúp mình hoàn thành việc nhanh gấp đôi",
                script: "Mở đầu bằng cảnh bàn làm việc tối giản → giới thiệu 3 thói quen → kêu gọi lưu video.",
                platform: .tiktok,
                status: .idea
            )
        ]
        socialAccounts = [
            SocialAccount(
                platform: .instagram,
                displayName: "Instagram Cá Nhân",
                username: "@instagram",
                profileURL: "https://www.instagram.com/instagram",
                note: "Chạm vào nút Mở để nhảy thẳng sang app Instagram"
            )
        ]
        save()
    }

    // MARK: - CRUD Helpers
    func addSchedule(_ item: ScheduleItem) {
        schedules.append(item)
        schedules.sort { $0.date < $1.date }
        if item.reminderEnabled {
            NotificationManager.shared.scheduleNotification(for: item)
        }
        save()
    }

    func updateSchedule(_ item: ScheduleItem) {
        if let idx = schedules.firstIndex(where: { $0.id == item.id }) {
            schedules[idx] = item
            schedules.sort { $0.date < $1.date }
            NotificationManager.shared.cancelNotification(for: item.id)
            if item.reminderEnabled && !item.isCompleted {
                NotificationManager.shared.scheduleNotification(for: item)
            }
            save()
        }
    }

    func deleteSchedule(_ item: ScheduleItem) {
        NotificationManager.shared.cancelNotification(for: item.id)
        schedules.removeAll { $0.id == item.id }
        save()
    }

    func addPlan(_ plan: PlanNote) {
        plans.insert(plan, at: 0)
        save()
    }

    func updatePlan(_ plan: PlanNote) {
        var updated = plan
        updated.updatedAt = Date()
        if let idx = plans.firstIndex(where: { $0.id == plan.id }) {
            plans[idx] = updated
            save()
        }
    }

    func deletePlan(_ plan: PlanNote) {
        plans.removeAll { $0.id == plan.id }
        save()
    }

    func addVideoIdea(_ idea: VideoIdea) {
        videoIdeas.insert(idea, at: 0)
        save()
    }

    func updateVideoIdea(_ idea: VideoIdea) {
        if let idx = videoIdeas.firstIndex(where: { $0.id == idea.id }) {
            videoIdeas[idx] = idea
            save()
        }
    }

    func deleteVideoIdea(_ idea: VideoIdea) {
        for att in idea.attachments {
            MediaStorageManager.shared.deleteAttachment(att)
        }
        videoIdeas.removeAll { $0.id == idea.id }
        save()
    }

    func addSocialAccount(_ account: SocialAccount) {
        socialAccounts.insert(account, at: 0)
        save()
    }

    func updateSocialAccount(_ account: SocialAccount) {
        if let idx = socialAccounts.firstIndex(where: { $0.id == account.id }) {
            socialAccounts[idx] = account
            save()
        }
    }

    func deleteSocialAccount(_ account: SocialAccount) {
        socialAccounts.removeAll { $0.id == account.id }
        save()
    }

    /// Syncs anniversary & partner birthday from UserProfile into yearly repeating ScheduleItems.
    func syncProfileDatesToSchedule() {
        let cal = Calendar.current
        let anniversaryTag = "[Hồ sơ: Kỷ niệm]"
        let birthdayTag = "[Hồ sơ: Sinh nhật]"

        // Remove old auto-synced profile reminders before recreating
        let oldAuto = schedules.filter { $0.note.contains(anniversaryTag) || $0.note.contains(birthdayTag) }
        for item in oldAuto {
            NotificationManager.shared.cancelNotification(for: item.id)
        }
        schedules.removeAll { $0.note.contains(anniversaryTag) || $0.note.contains(birthdayTag) }

        guard userProfile.hasPartner else {
            save()
            return
        }

        let partnerLabel = userProfile.partnerName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            ? "người ấy"
            : userProfile.partnerName.trimmingCharacters(in: .whitespacesAndNewlines)

        if userProfile.hasAnniversary {
            let comps = cal.dateComponents([.year, .month, .day], from: userProfile.anniversaryDate)
            let morning = cal.date(from: DateComponents(year: comps.year, month: comps.month, day: comps.day, hour: 8, minute: 0)) ?? userProfile.anniversaryDate
            let item = ScheduleItem(
                title: "Ngày kỷ niệm với \(partnerLabel) 💚",
                note: "Nhắc tự động hàng năm \(anniversaryTag)",
                date: morning,
                isCompleted: false,
                reminderEnabled: true,
                reminderMinutesBefore: 0,
                repeatRule: .yearly,
                category: "Kỷ niệm"
            )
            addSchedule(item)
        }

        if userProfile.hasPartnerBirthday {
            let comps = cal.dateComponents([.year, .month, .day], from: userProfile.partnerBirthday)
            let morning = cal.date(from: DateComponents(year: comps.year, month: comps.month, day: comps.day, hour: 8, minute: 0)) ?? userProfile.partnerBirthday
            let item = ScheduleItem(
                title: "Sinh nhật \(partnerLabel) 🎂",
                note: "Nhớ chuẩn bị quà nhé! \(birthdayTag)",
                date: morning,
                isCompleted: false,
                reminderEnabled: true,
                reminderMinutesBefore: 0,
                repeatRule: .yearly,
                category: "Sinh nhật"
            )
            addSchedule(item)
        }
        save()
    }

    // MARK: - Backup & Restore (Google Drive via iOS Files)
    func makeBackupDocument() -> BackupDocument? {
        let backup = AppBackupData(
            schedules: schedules,
            plans: plans,
            videoIdeas: videoIdeas,
            socialAccounts: socialAccounts,
            userProfile: userProfile
        )
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted]
        guard let data = try? encoder.encode(backup) else { return nil }
        return BackupDocument(data: data)
    }

    func restore(from url: URL) throws -> Int {
        let accessed = url.startAccessingSecurityScopedResource()
        defer {
            if accessed { url.stopAccessingSecurityScopedResource() }
        }
        let data = try Data(contentsOf: url)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let decoded = try decoder.decode(AppBackupData.self, from: data)
        self.schedules = decoded.schedules
        self.plans = decoded.plans
        self.videoIdeas = decoded.videoIdeas
        self.socialAccounts = decoded.socialAccounts
        if let profile = decoded.userProfile {
            self.userProfile = profile
        }
        save()
        return schedules.count + plans.count + videoIdeas.count + socialAccounts.count
    }
}
