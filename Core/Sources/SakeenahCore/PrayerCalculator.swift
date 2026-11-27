import Foundation
import Adhan

public enum PrayerCalculator {
    public static func calendar(for place: Place) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = place.timeZone
        return calendar
    }

    public static func schedule(preferences p: Preferences, from now: Date = .now, days: Int = 30) -> Schedule {
        guard p.place.isValid, days > 0 else { return Schedule() }
        let calendar = calendar(for: p.place)
        let coordinates = Coordinates(latitude: p.place.latitude, longitude: p.place.longitude)
        var raw: [(PrayerName, Date)] = []
        var sunrises: [Date] = []
        var missing: [Date] = []
        // The extra day provides the upper bound for the last Isha's iqama.
        for offset in 0...days {
            guard let day = calendar.date(byAdding: .day, value: offset, to: calendar.startOfDay(for: now)) else { continue }
            var params = method(p.method).params
            params.madhab = p.hanafi ? .hanafi : .shafi
            params.highLatitudeRule = p.highLatitudeSeventh && abs(p.place.latitude) >= 48 ? .seventhOfTheNight : .middleOfTheNight
            var islamic = Calendar(identifier: .islamicUmmAlQura)
            islamic.timeZone = p.place.timeZone
            if p.method == .ummAlQura && p.ramadanIshaExtension && islamic.component(.month, from: day) == 9 {
                params.adjustments.isha += 30
            }
            let components = calendar.dateComponents([.year, .month, .day], from: day)
            guard let times = PrayerTimes(coordinates: coordinates, date: components, calculationParameters: params) else {
                if offset < days { missing.append(day) }
                continue
            }
            let daily: [(PrayerName, Date)] = [(.fajr, times.fajr), (.dhuhr, times.dhuhr), (.asr, times.asr), (.maghrib, times.maghrib), (.isha, times.isha)]
            let adjusted = daily.map { prayer, date in
                (prayer, date.addingTimeInterval(Double(max(-30, min(30, p.adjustments[prayer.rawValue] ?? 0))) * 60))
            }
            // Reject user adjustments that invert the daily prayer order.
            guard zip(adjusted, adjusted.dropFirst()).allSatisfy({ $0.0.1 < $0.1.1 }) else {
                if offset < days { missing.append(day) }
                continue
            }
            raw += adjusted
            if offset < days { sunrises.append(times.sunrise) }
        }
        raw.sort { $0.1 < $1.1 }
        guard let end = calendar.date(byAdding: .day, value: days, to: calendar.startOfDay(for: now)) else { return Schedule() }
        let events = raw.enumerated().compactMap { index, item -> PrayerEvent? in
            guard item.1 < end else { return nil }
            // Missing tomorrow's Fajr must not create a fabricated upper bound.
            let next = index + 1 < raw.count ? raw[index + 1].1 : nil
            let iqama = next.flatMap { boundary -> Date? in
                guard boundary.timeIntervalSince(item.1) < 24 * 3600 else { return nil }
                return p.rule(for: item.0).date(after: item.1, before: boundary, calendar: calendar)
            }
            return PrayerEvent(prayer: item.0, adhan: item.1, iqama: iqama)
        }
        return Schedule(events: events, sunrises: sunrises, unavailableDays: missing)
    }

    public static func qibla(for place: Place) -> Double {
        Qibla(coordinates: Coordinates(latitude: place.latitude, longitude: place.longitude)).direction
    }

    private static func method(_ choice: CalculationChoice) -> CalculationMethod {
        switch choice {
        case .ummAlQura: return .ummAlQura
        case .muslimWorldLeague: return .muslimWorldLeague
        case .egyptian: return .egyptian
        case .karachi: return .karachi
        case .northAmerica: return .northAmerica
        case .dubai: return .dubai
        case .singapore: return .singapore
        }
    }
}
