import XCTest
@testable import SakeenahCore

final class CoreTests: XCTestCase {
    private func date(_ string: String) -> Date { ISO8601DateFormatter().date(from: string)! }
    private func configured() -> Preferences {
        var p = Preferences(); p.configured = true; return p
    }

    func testFullQuranIsCompleteAndSequential() throws {
        let library = try QuranLibrary()
        XCTAssertEqual(library.surahs.count, 114)
        XCTAssertEqual(library.ayahs.count, 6236)
        XCTAssertEqual(Set(library.ayahs.map(\.id)).count, 6236)
        XCTAssertEqual(library.verses(in: 2).count, 286)
        XCTAssertEqual(library.ayahs.last?.surah, 114)
        XCTAssertEqual(library.ayahs.last?.number, 6)
    }

    func testArabicSearchDoesNotChangeDisplayText() {
        XCTAssertEqual(QuranLibrary.searchKey("ٱلْحَمْدُ"), QuranLibrary.searchKey("الحمد"))
        XCTAssertEqual(QuranLibrary.searchKey("إِبْرَاهِيم"), "ابراهيم")
    }

    func testMakkahMatchesUpstreamReferenceFixture() {
        // Adhan Swift 1.5.0 Tests/Resources/Times/Makkah-UmmAlQura.json.
        // This is a numerical regression fixture, not an assertion of today's official timetable.
        var p = configured()
        p.place = Place(name: "Makkah fixture", latitude: 21.427009, longitude: 39.828685, timeZoneID: "Asia/Riyadh")
        let schedule = PrayerCalculator.schedule(preferences: p, from: date("2016-01-05T09:00:00Z"), days: 1)
        let expected = ["2016-01-05T02:38:00Z", "2016-01-05T09:26:00Z", "2016-01-05T12:31:00Z", "2016-01-05T14:52:00Z", "2016-01-05T16:22:00Z"]
        XCTAssertEqual(schedule.events.count, 5)
        for (event, target) in zip(schedule.events, expected) {
            XCTAssertLessThanOrEqual(abs(event.adhan.timeIntervalSince(date(target))), 60)
        }
    }

    func testNextPrayerAfterIshaIsTomorrowFajr() {
        let p = configured()
        let now = date("2026-11-27T20:00:00Z")
        let s = PrayerCalculator.schedule(preferences: p, from: now, days: 3)
        XCTAssertEqual(s.next(after: now)?.prayer, .fajr)
        XCTAssertTrue(s.next(after: now)!.adhan > now)
    }

    func testSunriseIsNotARequiredPrayerOrNotification() {
        let s = PrayerCalculator.schedule(preferences: configured(), from: date("2026-11-27T09:00:00Z"), days: 2)
        XCTAssertEqual(s.events.count, 10)
        XCTAssertEqual(s.sunrises.count, 2)
    }

    func testLondonDSTDatesKeepFiveDailyPrayers() {
        var p = configured(); p.place = Place.presets[3]; p.method = .muslimWorldLeague
        let start = date("2026-03-28T12:00:00Z")
        let s = PrayerCalculator.schedule(preferences: p, from: start, days: 3)
        let calendar = PrayerCalculator.calendar(for: p.place)
        for offset in 0..<3 {
            let day = calendar.date(byAdding: .day, value: offset, to: start)!
            XCTAssertEqual(s.events.filter { calendar.isDate($0.adhan, inSameDayAs: day) }.count, 5)
        }
        XCTAssertTrue(zip(s.events, s.events.dropFirst()).allSatisfy { $0.0.adhan < $0.1.adhan })
    }

    func testRamadanIshaExtensionIsExactlyThirtyMinutes() {
        var a = configured(); a.ramadanIshaExtension = false
        var b = a; b.ramadanIshaExtension = true
        let day = date("2026-02-25T09:00:00Z")
        let normal = PrayerCalculator.schedule(preferences: a, from: day, days: 1)
        let ramadan = PrayerCalculator.schedule(preferences: b, from: day, days: 1)
        XCTAssertEqual(ramadan.events.last!.adhan.timeIntervalSince(normal.events.last!.adhan), 1800, accuracy: 1)
        XCTAssertEqual(ramadan.events.first?.adhan, normal.events.first?.adhan)
    }

    func testInvalidCoordinateAndTimeZoneAreRejected() {
        var p = configured(); p.place.latitude = 100
        XCTAssertTrue(PrayerCalculator.schedule(preferences: p).events.isEmpty)
        p.place.latitude = 24; p.place.timeZoneID = "Invalid/Zone"
        XCTAssertFalse(p.place.isValid)
    }

    func testPolarDayDoesNotFabricateTimes() {
        var p = configured()
        p.place = Place(name: "Tromso", latitude: 69.6492, longitude: 18.9553, timeZoneID: "Europe/Oslo")
        let s = PrayerCalculator.schedule(preferences: p, from: date("2026-06-21T09:00:00Z"), days: 1)
        XCTAssertTrue(s.events.isEmpty)
        XCTAssertEqual(s.unavailableDays.count, 1)
    }

    func testIqamaRejectsFixedTimeBeforeAdhan() {
        let adhan = date("2026-11-27T09:00:00Z")
        var rule = IqamaRule(); rule.fixed = true; rule.hour = 11
        let calendar = PrayerCalculator.calendar(for: Place.presets[0])
        XCTAssertNil(rule.date(after: adhan, before: adhan.addingTimeInterval(3 * 3600), calendar: calendar))
    }

    func testIqamaRejectsDelayAcrossNextPrayer() {
        let adhan = date("2026-11-27T09:00:00Z")
        let calendar = PrayerCalculator.calendar(for: Place.presets[0])
        XCTAssertNil(IqamaRule(delayMinutes: 60).date(after: adhan, before: adhan.addingTimeInterval(1800), calendar: calendar))
    }

    func testRelativeIqamaWorksAcrossMidnight() {
        let adhan = date("2026-11-27T20:50:00Z") // 23:50 in Riyadh.
        let calendar = PrayerCalculator.calendar(for: Place.presets[0])
        let iqama = IqamaRule(delayMinutes: 20).date(after: adhan, before: adhan.addingTimeInterval(5 * 3600), calendar: calendar)!
        XCTAssertEqual(calendar.component(.hour, from: iqama), 0)
        XCTAssertEqual(calendar.component(.day, from: iqama), 28)
    }

    func testAlertPlanIsChronologicalBoundedAndFutureOnly() {
        var p = configured(); p.adhanAlerts = true; p.iqamaAlerts = true
        let now = date("2026-11-27T09:00:00Z")
        let s = PrayerCalculator.schedule(preferences: p, from: now, days: 30)
        let plan = NotificationPlan.make(events: s.events, preferences: p, now: now)
        XCTAssertEqual(plan.count, 60)
        XCTAssertEqual(Set(plan.map(\.id)).count, plan.count)
        XCTAssertTrue(plan.allSatisfy { $0.date > now })
        XCTAssertTrue(zip(plan, plan.dropFirst()).allSatisfy { $0.0.date <= $0.1.date })
    }

    func testUnconfiguredAppNeverSchedulesNotifications() {
        var p = Preferences(); p.adhanAlerts = true
        let now = date("2026-11-27T09:00:00Z")
        XCTAssertTrue(NotificationPlan.make(events: PrayerCalculator.schedule(preferences: p, from: now).events, preferences: p, now: now).isEmpty)
    }

    func testIqamaReminderNeverComesBeforeAdhan() {
        var p = configured(); p.iqamaAlerts = true; p.iqamaLeadMinutes = 30
        let now = date("2026-11-27T09:00:00Z")
        let event = PrayerEvent(prayer: .asr, adhan: now.addingTimeInterval(3600), iqama: now.addingTimeInterval(4200))
        XCTAssertTrue(NotificationPlan.make(events: [event], preferences: p, now: now).isEmpty)
    }

    func testWidgetSnapshotSurvivesCodableRoundTrip() throws {
        let p = configured()
        let s = PrayerCalculator.schedule(preferences: p, from: date("2026-11-27T09:00:00Z"), days: 3)
        let snapshot = WidgetSnapshot(preferences: p, events: s.events)
        let copy = try JSONDecoder().decode(WidgetSnapshot.self, from: JSONEncoder().encode(snapshot))
        XCTAssertEqual(copy.events, snapshot.events)
        XCTAssertEqual(copy.timeZoneID, "Asia/Riyadh")
    }

    func testDhikrIDsAndReferencesAreComplete() {
        XCTAssertEqual(Set(Dhikr.library.map(\.id)).count, Dhikr.library.count)
        XCTAssertTrue(Dhikr.library.allSatisfy { !$0.text.isEmpty && !$0.reference.isEmpty && $0.sourceURL.hasPrefix("https://") })
        XCTAssertTrue(DhikrCategory.allCases.allSatisfy { category in Dhikr.library.contains { $0.category == category } })
    }
}
