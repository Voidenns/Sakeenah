import Foundation

public enum PrayerName: String, Codable, CaseIterable, Identifiable {
    case fajr, dhuhr, asr, maghrib, isha
    public var id: String { rawValue }
    public var title: String {
        switch self {
        case .fajr: return "الفجر"
        case .dhuhr: return "الظهر"
        case .asr: return "العصر"
        case .maghrib: return "المغرب"
        case .isha: return "العشاء"
        }
    }
    public var symbol: String {
        switch self {
        case .fajr: return "sun.horizon"
        case .dhuhr: return "sun.max"
        case .asr: return "sun.haze"
        case .maghrib: return "sunset"
        case .isha: return "moon.stars"
        }
    }
}

public enum CalculationChoice: String, CaseIterable, Codable, Identifiable {
    case ummAlQura, muslimWorldLeague, egyptian, karachi, northAmerica, dubai, singapore
    public var id: String { rawValue }
    public var title: String {
        switch self {
        case .ummAlQura: return "أم القرى"
        case .muslimWorldLeague: return "رابطة العالم الإسلامي"
        case .egyptian: return "الهيئة المصرية للمساحة"
        case .karachi: return "جامعة العلوم الإسلامية — كراتشي"
        case .northAmerica: return "أمريكا الشمالية"
        case .dubai: return "دبي"
        case .singapore: return "سنغافورة"
        }
    }
}

public struct Place: Codable, Equatable, Identifiable {
    public var name: String
    public var latitude: Double
    public var longitude: Double
    public var timeZoneID: String
    public var id: String { "\(latitude),\(longitude),\(timeZoneID)" }
    public init(name: String, latitude: Double, longitude: Double, timeZoneID: String) {
        self.name = name; self.latitude = latitude; self.longitude = longitude; self.timeZoneID = timeZoneID
    }
    public var timeZone: TimeZone { TimeZone(identifier: timeZoneID) ?? .gmt }
    public var isValid: Bool {
        latitude.isFinite && longitude.isFinite && (-90...90).contains(latitude)
            && (-180...180).contains(longitude) && TimeZone(identifier: timeZoneID) != nil
    }
    public static let presets: [Place] = [
        .init(name: "الرياض", latitude: 24.7136, longitude: 46.6753, timeZoneID: "Asia/Riyadh"),
        .init(name: "مكة المكرمة", latitude: 21.4225, longitude: 39.8262, timeZoneID: "Asia/Riyadh"),
        .init(name: "الدمام", latitude: 26.4207, longitude: 50.0888, timeZoneID: "Asia/Riyadh"),
        .init(name: "لندن", latitude: 51.5074, longitude: -0.1278, timeZoneID: "Europe/London"),
        .init(name: "نيويورك", latitude: 40.7128, longitude: -74.0060, timeZoneID: "America/New_York"),
        .init(name: "كوالالمبور", latitude: 3.1390, longitude: 101.6869, timeZoneID: "Asia/Kuala_Lumpur"),
        .init(name: "سيدني", latitude: -33.8688, longitude: 151.2093, timeZoneID: "Australia/Sydney")
    ]
}

public struct IqamaRule: Codable, Equatable {
    public var fixed = false
    public var delayMinutes = 20
    public var hour = 13
    public var minute = 0
    public init(delayMinutes: Int = 20) { self.delayMinutes = delayMinutes }

    public func date(after adhan: Date, before nextAdhan: Date, calendar: Calendar) -> Date? {
        let candidate: Date?
        if fixed {
            guard (0...23).contains(hour), (0...59).contains(minute) else { return nil }
            candidate = calendar.date(bySettingHour: hour, minute: minute, second: 0, of: adhan)
        } else {
            guard (1...180).contains(delayMinutes) else { return nil }
            candidate = adhan.addingTimeInterval(Double(delayMinutes) * 60)
        }
        guard let result = candidate, result > adhan, result < nextAdhan else { return nil }
        return result
    }
}

public struct Preferences: Codable, Equatable {
    public var place: Place = Place.presets[0]
    public var configured = false
    public var method: CalculationChoice = .ummAlQura
    public var hanafi = false
    public var highLatitudeSeventh = true
    public var ramadanIshaExtension = true
    public var adhanAlerts = false
    public var iqamaAlerts = false
    public var iqamaLeadMinutes = 5
    public var adjustments: [String: Int] = [:]
    public var iqama: [String: IqamaRule] = [:]
    public var readerSize = 30.0
    public var dailyGoal = 10
    public init() {}
    public func rule(for prayer: PrayerName) -> IqamaRule {
        iqama[prayer.rawValue] ?? IqamaRule(delayMinutes: prayer == .maghrib ? 10 : 20)
    }
}

public struct PrayerEvent: Codable, Equatable, Identifiable {
    public let prayer: PrayerName
    public let adhan: Date
    public let iqama: Date?
    public var id: String { "\(prayer.rawValue)-\(Int(adhan.timeIntervalSince1970))" }
    public init(prayer: PrayerName, adhan: Date, iqama: Date?) {
        self.prayer = prayer; self.adhan = adhan; self.iqama = iqama
    }
}

public struct Schedule: Codable, Equatable {
    public var events: [PrayerEvent]
    public var sunrises: [Date]
    public var unavailableDays: [Date]
    public init(events: [PrayerEvent] = [], sunrises: [Date] = [], unavailableDays: [Date] = []) {
        self.events = events; self.sunrises = sunrises; self.unavailableDays = unavailableDays
    }
    public func next(after now: Date) -> PrayerEvent? { events.first { $0.adhan > now } }
}

public struct ReadingMark: Codable, Equatable {
    public var surah: Int
    public var ayah: Int
    public init(surah: Int, ayah: Int) { self.surah = surah; self.ayah = ayah }
}

public struct WidgetSnapshot: Codable {
    public var place: String
    public var timeZoneID: String
    public var generatedAt: Date
    public var events: [PrayerEvent]
    public var configured: Bool
    public init(preferences: Preferences, events: [PrayerEvent], now: Date = .now) {
        place = preferences.place.name; timeZoneID = preferences.place.timeZoneID
        generatedAt = now; self.events = events; configured = preferences.configured
    }
}
