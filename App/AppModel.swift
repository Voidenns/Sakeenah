import SwiftUI
import CoreLocation
import WidgetKit
import SakeenahCore

@MainActor
final class AppModel: ObservableObject {
    @Published var preferences: Preferences
    @Published var schedule = Schedule()
    @Published var reading: ReadingMark?
    @Published var favorites: Set<String>
    @Published var notificationMessage = ""
    @Published var selectedTab = 0
    let notifier = PrayerNotifier()
    let quran: QuranLibrary?
    let quranLoadError: String?
    private var refreshTask: Task<Void, Never>?

    init() {
        preferences = SharedStore.load(Preferences.self, key: "preferences") ?? Preferences()
        reading = SharedStore.load(ReadingMark.self, key: "reading")
        favorites = Set(SharedStore.load([String].self, key: "favorites") ?? [])
        do { quran = try QuranLibrary(); quranLoadError = nil }
        catch { quran = nil; quranLoadError = error.localizedDescription }
        refresh()
    }

    func refresh() {
        schedule = PrayerCalculator.schedule(preferences: preferences)
        SharedStore.save(preferences, key: "preferences")
        SharedStore.save(WidgetSnapshot(preferences: preferences, events: schedule.events), key: "widget")
        WidgetCenter.shared.reloadAllTimelines()
        let previous = refreshTask
        previous?.cancel()
        let events = schedule.events
        let p = preferences
        refreshTask = Task {
            await previous?.value
            guard !Task.isCancelled else { return }
            let message = await notifier.replace(events: events, preferences: p)
            guard !Task.isCancelled else { return }
            notificationMessage = message
        }
    }

    func applyPlace(_ place: Place) {
        guard place.isValid else { return }
        preferences.place = place
        preferences.configured = true
        refresh()
    }

    func saveReading(surah: Int, ayah: Int) {
        reading = ReadingMark(surah: surah, ayah: ayah)
        SharedStore.save(reading, key: "reading")
    }

    func toggleFavorite(_ id: String) {
        if favorites.contains(id) { favorites.remove(id) } else { favorites.insert(id) }
        SharedStore.save(Array(favorites).sorted(), key: "favorites")
    }

    func requestAlerts() async {
        do {
            if try await notifier.requestPermission() { refresh() }
            else { notificationMessage = "الإشعارات غير مسموحة. يمكنك تفعيلها من إعدادات iPhone." }
        } catch { notificationMessage = error.localizedDescription }
    }

    func time(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ar_SA")
        formatter.timeZone = preferences.place.timeZone
        formatter.dateFormat = "h:mm a"
        return formatter.string(from: date)
    }
}

@MainActor
final class LocationService: NSObject, ObservableObject, @preconcurrency CLLocationManagerDelegate {
    @Published var isLoading = false
    @Published var message = ""
    private let manager = CLLocationManager()
    private let geocoder = CLGeocoder()
    var onResolved: ((Place) -> Void)?
    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
    }
    func request() {
        isLoading = true
        message = ""
        switch manager.authorizationStatus {
        case .notDetermined: manager.requestWhenInUseAuthorization()
        case .authorizedWhenInUse, .authorizedAlways: manager.requestLocation()
        default: isLoading = false; message = "إذن الموقع غير متاح. اختر مدينة أو أدخل الإحداثيات يدويًا."
        }
    }
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        if isLoading { request() }
    }
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { isLoading = false; return }
        geocoder.reverseGeocodeLocation(location) { [weak self] placemarks, error in
            Task { @MainActor in
                guard let self else { return }
                self.isLoading = false
                guard let placemark = placemarks?.first, let zone = placemark.timeZone else {
                    self.message = "تعذر تحديد المنطقة الزمنية. اختر الموقع يدويًا لتجنب توقيت خاطئ."
                    return
                }
                self.onResolved?(Place(name: placemark.locality ?? placemark.administrativeArea ?? "موقعي",
                    latitude: location.coordinate.latitude, longitude: location.coordinate.longitude, timeZoneID: zone.identifier))
            }
        }
    }
    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        isLoading = false
        message = "تعذر تحديد موقعك. يمكنك اختيار المدينة يدويًا."
    }
}
