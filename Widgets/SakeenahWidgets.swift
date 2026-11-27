import SwiftUI
import WidgetKit
import SakeenahCore

struct PrayerEntry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSnapshot?
    var next: PrayerEvent? {
        guard snapshot?.configured == true else { return nil }
        return snapshot?.events.first { $0.adhan > date }
    }
}

struct PrayerProvider: TimelineProvider {
    func placeholder(in context: Context) -> PrayerEntry { PrayerEntry(date: .now, snapshot: nil) }
    func getSnapshot(in context: Context, completion: @escaping (PrayerEntry) -> Void) {
        completion(PrayerEntry(date: .now, snapshot: SharedStore.load(WidgetSnapshot.self, key: "widget")))
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<PrayerEntry>) -> Void) {
        let now = Date.now
        let snapshot = SharedStore.load(WidgetSnapshot.self, key: "widget")
        let boundaries = Array((snapshot?.events ?? []).filter { $0.adhan > now }.prefix(80).map(\.adhan))
        var entries = [PrayerEntry(date: now, snapshot: snapshot)]
        entries += boundaries.map { PrayerEntry(date: $0, snapshot: snapshot) }
        let reload = boundaries.last?.addingTimeInterval(60) ?? now.addingTimeInterval(3600)
        completion(Timeline(entries: entries, policy: .after(reload)))
    }
}

struct NextPrayerView: View {
    @Environment(\.widgetFamily) private var family
    let entry: PrayerEntry
    var body: some View {
        Group {
            if let next = entry.next {
                switch family {
                case .accessoryInline:
                    Label { Text("\(next.prayer.title) \(next.adhan, style: .time)") } icon: { Image(systemName: next.prayer.symbol) }
                case .accessoryCircular:
                    VStack(spacing: 3) {
                        Image(systemName: next.prayer.symbol)
                        countdown(next).font(.caption2)
                    }
                case .accessoryRectangular:
                    VStack(alignment: .leading, spacing: 4) {
                        Text("صلاة \(next.prayer.title)").font(.headline)
                        countdown(next).font(.title3)
                        Text(entry.snapshot?.place ?? "").font(.caption2)
                    }
                default:
                    VStack(alignment: .leading, spacing: 10) {
                        Label("الصلاة القادمة", systemImage: next.prayer.symbol).font(.caption).foregroundStyle(.secondary)
                        Text(next.prayer.title).font(.title.bold())
                        countdown(next).font(.title2).minimumScaleFactor(0.5)
                        Text(entry.snapshot?.place ?? "").font(.caption).foregroundStyle(.secondary)
                    }.frame(maxWidth: .infinity, alignment: .leading)
                }
            } else {
                VStack(alignment: .leading, spacing: 6) {
                    Image(systemName: "moon.stars")
                    Text(entry.snapshot?.configured == true ? "افتح سَكينة لتحديث المواقيت" : "افتح سَكينة وحدد موقعك").font(.caption)
                }
            }
        }
        .environment(\.locale, Locale(identifier: "ar_SA"))
        .environment(\.layoutDirection, .rightToLeft)
        .environment(\.timeZone, TimeZone(identifier: entry.snapshot?.timeZoneID ?? "Asia/Riyadh") ?? .gmt)
        .containerBackground(for: .widget) { Color(red: 0.06, green: 0.22, blue: 0.18).opacity(0.14) }
        .widgetURL(URL(string: "sakeenah://prayers"))
    }
    private func countdown(_ next: PrayerEvent) -> some View {
        Text(timerInterval: entry.date...max(entry.date, next.adhan), pauseTime: next.adhan, countsDown: true)
            .monospacedDigit().environment(\.layoutDirection, .leftToRight)
    }
}

struct NextPrayerWidget: Widget {
    let kind = "Sakeenah.NextPrayer"
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: PrayerProvider()) { NextPrayerView(entry: $0) }
            .configurationDisplayName("الصلاة القادمة")
            .description("الوقت المتبقي للصلاة على الشاشة الرئيسية وشاشة القفل.")
            .supportedFamilies([.systemSmall, .accessoryInline, .accessoryCircular, .accessoryRectangular])
    }
}

struct DhikrEntry: TimelineEntry { let date: Date }
struct DhikrProvider: TimelineProvider {
    func placeholder(in context: Context) -> DhikrEntry { DhikrEntry(date: .now) }
    func getSnapshot(in context: Context, completion: @escaping (DhikrEntry) -> Void) { completion(DhikrEntry(date: .now)) }
    func getTimeline(in context: Context, completion: @escaping (Timeline<DhikrEntry>) -> Void) {
        let now = Date.now
        let interval: TimeInterval = 6 * 3600
        let boundary = Date(timeIntervalSince1970: (floor(now.timeIntervalSince1970 / interval) + 1) * interval)
        var entries = [DhikrEntry(date: now)]
        entries += (0..<4).map { DhikrEntry(date: boundary.addingTimeInterval(Double($0) * interval)) }
        completion(Timeline(entries: entries, policy: .atEnd))
    }
}
struct DhikrWidget: Widget {
    let kind = "Sakeenah.Dhikr"
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: DhikrProvider()) { entry in
            VStack(alignment: .leading, spacing: 8) {
                Label("لحظة ذكر", systemImage: "leaf").font(.caption).foregroundStyle(.secondary)
                Text(Dhikr.rotating(at: entry.date).text).font(.headline).lineLimit(5).minimumScaleFactor(0.7)
                Text(Dhikr.rotating(at: entry.date).reference).font(.caption2).foregroundStyle(.secondary)
            }.frame(maxWidth: .infinity, alignment: .leading)
                .environment(\.layoutDirection, .rightToLeft)
                .containerBackground(.fill.tertiary, for: .widget)
                .widgetURL(URL(string: "sakeenah://adhkar"))
        }
        .configurationDisplayName("لحظة ذكر")
        .description("ذكر موثق يتغير كل ست ساعات.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

struct PrayerDayWidget: Widget {
    let kind = "Sakeenah.PrayerDay"
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: PrayerProvider()) { entry in
            VStack(alignment: .leading, spacing: 12) {
                Label("مواقيتك القادمة", systemImage: "sun.horizon").font(.headline)
                if entry.snapshot?.configured == true, entry.next != nil {
                    HStack(alignment: .top, spacing: 12) {
                        ForEach(Array((entry.snapshot?.events ?? []).filter { $0.adhan > entry.date }.prefix(5))) { event in
                            VStack(spacing: 8) {
                                Image(systemName: event.prayer.symbol)
                                Text(event.prayer.title).font(.caption.bold())
                                Text(event.adhan, style: .time).font(.caption2).monospacedDigit()
                            }.frame(maxWidth: .infinity)
                        }
                    }
                    Text(entry.snapshot?.place ?? "").font(.caption2).foregroundStyle(.secondary)
                } else { Text("افتح سَكينة لتحديث موقعك ومواقيتك.").font(.caption) }
            }
            .environment(\.locale, Locale(identifier: "ar_SA"))
            .environment(\.layoutDirection, .rightToLeft)
            .environment(\.timeZone, TimeZone(identifier: entry.snapshot?.timeZoneID ?? "Asia/Riyadh") ?? .gmt)
            .containerBackground(.fill.tertiary, for: .widget)
            .widgetURL(URL(string: "sakeenah://prayers"))
        }
        .configurationDisplayName("مواقيت الصلاة")
        .description("خمس صلوات قادمة في نظرة واحدة.")
        .supportedFamilies([.systemMedium])
    }
}

@main
struct SakeenahWidgetBundle: WidgetBundle {
    var body: some Widget {
        NextPrayerWidget()
        DhikrWidget()
        PrayerDayWidget()
    }
}
