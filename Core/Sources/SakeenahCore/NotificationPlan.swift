import Foundation

public struct PlannedAlert: Equatable, Identifiable {
    public enum Kind: String { case adhan, iqama }
    public let id: String
    public let date: Date
    public let title: String
    public let body: String
    public let kind: Kind
}

public enum NotificationPlan {
    // Leave room for other app notifications; the OS queue is finite.
    public static func make(events: [PrayerEvent], preferences: Preferences, now: Date, limit: Int = 60) -> [PlannedAlert] {
        guard preferences.configured else { return [] }
        var alerts: [PlannedAlert] = []
        for event in events {
            if preferences.adhanAlerts && event.adhan > now {
                alerts.append(PlannedAlert(id: "sakeenah.adhan.\(event.id)", date: event.adhan,
                    title: "حان وقت صلاة \(event.prayer.title)", body: "حسب \(preferences.method.title) — \(preferences.place.name)", kind: .adhan))
            }
            if preferences.iqamaAlerts, let iqama = event.iqama {
                let lead = max(1, min(30, preferences.iqamaLeadMinutes))
                let date = iqama.addingTimeInterval(-Double(lead) * 60)
                if date > now && date >= event.adhan {
                    alerts.append(PlannedAlert(id: "sakeenah.iqama.\(event.id)", date: date,
                        title: "اقتربت إقامة \(event.prayer.title)", body: "باقي \(lead) دقائق على الإقامة التي ضبطتها.", kind: .iqama))
                }
            }
        }
        return Array(alerts.sorted { $0.date == $1.date ? $0.id < $1.id : $0.date < $1.date }.prefix(max(0, min(limit, 60))))
    }
}
