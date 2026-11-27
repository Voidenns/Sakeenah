import Foundation
import UserNotifications
import SakeenahCore

@MainActor
final class PrayerNotifier {
    private let center = UNUserNotificationCenter.current()
    func requestPermission() async throws -> Bool {
        try await center.requestAuthorization(options: [.alert, .sound, .badge])
    }
    func replace(events: [PrayerEvent], preferences: Preferences) async -> String {
        let settings = await center.notificationSettings()
        guard !Task.isCancelled else { return "" }
        let pending = await center.pendingNotificationRequests()
        guard !Task.isCancelled else { return "" }
        let old = pending.filter { $0.identifier.hasPrefix("sakeenah.") }.map(\.identifier)
        center.removePendingNotificationRequests(withIdentifiers: old)
        guard preferences.configured, preferences.adhanAlerts || preferences.iqamaAlerts else { return "التنبيهات متوقفة حسب اختيارك." }
        guard settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional else {
            return "فعّل إذن الإشعارات لاستلام التنبيهات."
        }
        let otherCount = pending.count - old.count
        let plan = NotificationPlan.make(events: events, preferences: preferences, now: .now, limit: max(0, 60 - otherCount))
        var scheduled: [PlannedAlert] = []
        for alert in plan {
            guard !Task.isCancelled else { return "" }
            let content = UNMutableNotificationContent()
            content.title = alert.title
            content.body = alert.body
            content.sound = .default
            var calendar = Calendar(identifier: .gregorian)
            calendar.timeZone = .gmt
            var components = calendar.dateComponents([.year, .month, .day, .hour, .minute, .second], from: alert.date)
            components.timeZone = .gmt
            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
            do {
                try await center.add(UNNotificationRequest(identifier: alert.id, content: content, trigger: trigger))
                scheduled.append(alert)
            } catch { return "تعذر جدولة بعض التنبيهات. افتح التطبيق للمحاولة مجددًا." }
        }
        guard let last = scheduled.last else { return "لا توجد تنبيهات قادمة ضمن الإعدادات الحالية." }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ar_SA")
        formatter.timeZone = preferences.place.timeZone
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return "التنبيهات مجدولة حتى \(formatter.string(from: last.date)). افتح التطبيق دوريًا لتجديدها."
    }
}
