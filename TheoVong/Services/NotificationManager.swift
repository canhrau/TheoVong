import Foundation
import UserNotifications

final class NotificationManager: NSObject, UNUserNotificationCenterDelegate {
    static let shared = NotificationManager()
    private override init() {
        super.init()
    }

    func configure() {
        let center = UNUserNotificationCenter.current()
        center.delegate = self
    }

    func requestPermission(completion: ((Bool) -> Void)? = nil) {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound]) { granted, _ in
            DispatchQueue.main.async {
                completion?(granted)
            }
        }
    }

    func scheduleNotification(for item: ScheduleItem) {
        let center = UNUserNotificationCenter.current()
        center.requestAuthorization(options: [.alert, .badge, .sound]) { granted, _ in
            guard granted else { return }
            let triggerDate = item.date.addingTimeInterval(TimeInterval(-item.reminderMinutesBefore * 60))
            let effectiveDate = (item.repeatRule == .none && triggerDate <= Date()) ? item.date : triggerDate
            if item.repeatRule == .none && effectiveDate <= Date() { return }

            let content = UNMutableNotificationContent()
            content.title = "Theo Vong • Nhắc lịch trình"
            content.body = item.note.isEmpty ? item.title : "\(item.title) — \(item.note)"
            content.sound = .default

            let cal = Calendar.current
            let trigger: UNCalendarNotificationTrigger
            switch item.repeatRule {
            case .none:
                let comps = cal.dateComponents([.year, .month, .day, .hour, .minute], from: effectiveDate)
                trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
            case .daily:
                let comps = cal.dateComponents([.hour, .minute], from: effectiveDate)
                trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
            case .weekly:
                let comps = cal.dateComponents([.weekday, .hour, .minute], from: effectiveDate)
                trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
            case .yearly:
                let comps = cal.dateComponents([.month, .day, .hour, .minute], from: effectiveDate)
                trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: true)
            }

            let request = UNNotificationRequest(identifier: item.id.uuidString, content: content, trigger: trigger)
            center.add(request)
        }
    }

    func sendTestNotification() {
        let center = UNUserNotificationCenter.current()
        center.requestAuthorization(options: [.alert, .badge, .sound]) { granted, _ in
            guard granted else { return }
            let content = UNMutableNotificationContent()
            content.title = "Theo Vong • Kiểm tra thông báo"
            content.body = "Thông báo lịch trình trên iPhone đã hoạt động bình thường!"
            content.sound = .default

            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 3, repeats: false)
            let request = UNNotificationRequest(identifier: "theovong_test_\(UUID().uuidString)", content: content, trigger: trigger)
            center.add(request)
        }
    }

    func cancelNotification(for id: UUID) {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [id.uuidString])
    }

    // Show notification banner + sound even when app is open in foreground
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .sound, .list])
    }
}
