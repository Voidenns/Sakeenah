import SwiftUI
import CoreLocation
import SakeenahCore

@MainActor
final class HeadingService: NSObject, ObservableObject, @preconcurrency CLLocationManagerDelegate {
    @Published var trueHeading: Double?
    @Published var accuracy: Double?
    private let manager = CLLocationManager()
    override init() { super.init(); manager.delegate = self; manager.headingFilter = 2 }
    func start() { if CLLocationManager.headingAvailable() { manager.startUpdatingHeading() } }
    func stop() { manager.stopUpdatingHeading() }
    func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {
        guard newHeading.headingAccuracy >= 0, newHeading.trueHeading >= 0 else { trueHeading = nil; return }
        trueHeading = newHeading.trueHeading
        accuracy = newHeading.headingAccuracy
    }
}

struct QiblaView: View {
    @EnvironmentObject private var model: AppModel
    @StateObject private var heading = HeadingService()
    private var bearing: Double { PrayerCalculator.qibla(for: model.preferences.place) }
    var body: some View {
        ScrollView {
            VStack(spacing: 28) {
                SectionTitle(title: "إلى البيت الحرام", caption: "الاتجاه من \(model.preferences.place.name)")
                ZStack {
                    Circle().stroke(Theme.accent.opacity(0.15), lineWidth: 2)
                    Circle().stroke(Theme.gold.opacity(0.5), style: StrokeStyle(lineWidth: 1, dash: [2, 9])).padding(18)
                    VStack { Text(heading.trueHeading == nil ? "الشمال الحقيقي" : "اتجاه الجهاز").font(.caption).foregroundStyle(.secondary); Spacer() }.padding(35)
                    Image(systemName: "location.north.fill").font(.system(size: 100)).foregroundStyle(Theme.accent)
                        .rotationEffect(.degrees(bearing - (heading.trueHeading ?? 0)))
                        .animation(.easeOut(duration: 0.25), value: heading.trueHeading)
                }.frame(width: 280, height: 280).environment(\.layoutDirection, .leftToRight)
                Text("\(bearing, specifier: "%.1f")°").font(.system(size: 42, weight: .light, design: .rounded))
                Text("درجة من الشمال الحقيقي باتجاه عقارب الساعة").font(.caption).foregroundStyle(.secondary)
                Surface {
                    if let accuracy = heading.accuracy, heading.trueHeading != nil {
                        Text("دقة البوصلة التقريبية: ±\(Int(accuracy))°")
                        Text("أبعد الهاتف عن المعادن والمغناطيس، وتأكد أن الموقع المختار هو موقعك الحالي.").font(.caption).foregroundStyle(.secondary)
                    } else {
                        Text("يعرض السهم اتجاه القبلة بالنسبة إلى الشمال.")
                        Text("بوصلة الشمال الحقيقي غير متاحة حاليًا؛ الرسم ثابت ولا يتبع حركة الجهاز.").font(.caption).foregroundStyle(.secondary)
                    }
                }
            }.padding(24)
        }.background(Theme.background).navigationTitle("القبلة")
            .onAppear { heading.start() }.onDisappear { heading.stop() }
    }
}
