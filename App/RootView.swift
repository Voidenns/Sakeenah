import SwiftUI
import SakeenahCore

struct RootView: View {
    @EnvironmentObject private var model: AppModel
    @State private var showSetup = false
    var body: some View {
        TabView(selection: $model.selectedTab) {
            NavigationStack { TodayView() }.tabItem { Label("اليوم", systemImage: "sun.horizon") }.tag(0)
            NavigationStack { QuranView() }.tabItem { Label("القرآن", systemImage: "book.closed") }.tag(1)
            NavigationStack { AdhkarView() }.tabItem { Label("الأذكار", systemImage: "leaf") }.tag(2)
            NavigationStack { QiblaView() }.tabItem { Label("القبلة", systemImage: "location.north.circle") }.tag(3)
            NavigationStack { SettingsView() }.tabItem { Label("الإعدادات", systemImage: "slider.horizontal.3") }.tag(4)
        }
        .onAppear { showSetup = !model.preferences.configured }
        .sheet(isPresented: $showSetup) { NavigationStack { PlacePicker(isOnboarding: true) } }
        .onOpenURL { url in
            guard url.scheme == "sakeenah" else { return }
            switch url.host {
            case "quran": model.selectedTab = 1
            case "adhkar": model.selectedTab = 2
            case "qibla": model.selectedTab = 3
            default: model.selectedTab = 0
            }
        }
    }
}

struct TodayView: View {
    @EnvironmentObject private var model: AppModel
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                HStack {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("سَكينة").font(.largeTitle.bold())
                        Text(hijriDate).font(.subheadline).foregroundStyle(.secondary)
                    }
                    Spacer()
                    NavigationLink { PlacePicker(isOnboarding: false) } label: {
                        Label(model.preferences.place.name, systemImage: "location.fill").font(.subheadline.bold())
                    }.buttonStyle(.bordered)
                }
                if !model.preferences.configured {
                    Text("اختر موقعك لتفعيل المواقيت والويدجت والتنبيهات.").foregroundStyle(.secondary)
                } else {
                    TimelineView(.periodic(from: .now, by: 1)) { context in
                        if let next = model.schedule.next(after: context.date) {
                            prayerHero(next, now: context.date)
                        } else {
                            Surface { Text("تعذرت المواقيت لهذا الموقع والتاريخ. راجع إعدادات الحساب والجهة المحلية.") }
                        }
                    }
                }
                HStack(spacing: 12) {
                    Button { model.selectedTab = 1 } label: {
                        Surface {
                            Image(systemName: "book.closed").font(.title2).foregroundStyle(Theme.accent)
                            Text("وردك اليومي").font(.headline)
                            Text(model.reading.map { "تابع من الآية \($0.ayah)" } ?? "ابدأ بخطوة هادئة").font(.caption).foregroundStyle(.secondary)
                        }
                    }.buttonStyle(.plain)
                    Button { model.selectedTab = 2 } label: {
                        Surface {
                            Image(systemName: "leaf").font(.title2).foregroundStyle(Theme.accent)
                            Text("لحظة ذكر").font(.headline)
                            Text("أذكارك بين يديك").font(.caption).foregroundStyle(.secondary)
                        }
                    }.buttonStyle(.plain)
                }
                if model.preferences.configured {
                    SectionTitle(title: "مواقيت اليوم", caption: "\(model.preferences.method.title) · الإقامة حسب إعداداتك")
                    Surface {
                        VStack(spacing: 18) {
                            HStack {
                                Text("الصلاة"); Spacer(); Text("الأذان").frame(minWidth: 78); Text("الإقامة").frame(minWidth: 78)
                            }.font(.caption).foregroundStyle(.secondary)
                            ForEach(todayEvents) { event in
                                HStack {
                                    Label(event.prayer.title, systemImage: event.prayer.symbol).font(.subheadline.bold())
                                    Spacer()
                                    Text(model.time(event.adhan)).frame(minWidth: 78)
                                    Text(event.iqama.map(model.time) ?? "غير مضبوطة").foregroundStyle(.secondary).frame(minWidth: 78)
                                }.font(.caption).monospacedDigit()
                            }
                            if let sunrise = model.schedule.sunrises.first {
                                Divider()
                                HStack { Label("الشروق", systemImage: "sunrise"); Spacer(); Text(model.time(sunrise)) }.font(.caption).foregroundStyle(.secondary)
                            }
                            if todayEvents.contains(where: { $0.iqama == nil }) {
                                Text("راجع وقت الإقامة؛ يجب أن يقع بعد الأذان وقبل الصلاة التالية.").font(.caption).foregroundStyle(.orange)
                            }
                        }
                    }
                }
                Surface {
                    VStack(alignment: .leading, spacing: 10) {
                        Label("فسحة للقلب", systemImage: "sparkles").font(.caption.bold()).foregroundStyle(Theme.accent)
                        Text(Dhikr.rotating(at: .now).text).font(.title3).lineSpacing(7)
                        Text(Dhikr.rotating(at: .now).reference).font(.caption).foregroundStyle(.secondary)
                    }
                }
                if !model.schedule.unavailableDays.isEmpty {
                    Text("بعض الأيام لا تتوفر لها مواقيت بهذه الطريقة، خصوصًا في المناطق القطبية. راجع مرجعًا محليًا معتمدًا.").font(.footnote).foregroundStyle(.secondary)
                }
            }.padding(20)
        }.background(Theme.background).toolbar(.hidden, for: .navigationBar)
    }

    private var todayEvents: [PrayerEvent] {
        let cal = PrayerCalculator.calendar(for: model.preferences.place)
        return model.schedule.events.filter { cal.isDate($0.adhan, inSameDayAs: .now) }
    }
    private var hijriDate: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ar_SA")
        formatter.calendar = Calendar(identifier: .islamicUmmAlQura)
        formatter.timeZone = model.preferences.place.timeZone
        formatter.dateFormat = "EEEE، d MMMM yyyy هـ"
        return formatter.string(from: .now)
    }
    private func prayerHero(_ event: PrayerEvent, now: Date) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack { Text("الصلاة القادمة").font(.subheadline); Spacer(); Image(systemName: event.prayer.symbol).font(.title) }.foregroundStyle(Theme.gold)
            HStack(alignment: .firstTextBaseline) {
                Text(event.prayer.title).font(.system(size: 40, weight: .semibold, design: .rounded))
                Spacer()
                Text(model.time(event.adhan)).font(.title3).monospacedDigit()
            }
            Text(timerInterval: now...max(now, event.adhan), pauseTime: event.adhan, countsDown: true)
                .font(.system(size: 42, weight: .light, design: .rounded)).monospacedDigit()
                .environment(\.layoutDirection, .leftToRight).frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityLabel("الوقت المتبقي على \(event.prayer.title)")
            if let iqama = event.iqama { Text("الإقامة التي ضبطتها: \(model.time(iqama))").font(.caption).foregroundStyle(.white.opacity(0.75)) }
        }.padding(26).foregroundStyle(.white).frame(maxWidth: .infinity, alignment: .leading)
            .background(LinearGradient(colors: [Theme.forest, Theme.accent], startPoint: .topLeading, endPoint: .bottomTrailing), in: RoundedRectangle(cornerRadius: 30))
    }
}
