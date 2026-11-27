import SwiftUI
import SakeenahCore

struct SettingsView: View {
    @EnvironmentObject private var model: AppModel
    var body: some View {
        Form {
            Section("الموقع والحساب") {
                NavigationLink { PlacePicker(isOnboarding: false) } label: { LabeledContent("الموقع", value: model.preferences.place.name) }
                LabeledContent("المنطقة الزمنية", value: model.preferences.place.timeZoneID).font(.caption)
                Picker("طريقة الحساب", selection: $model.preferences.method) {
                    ForEach(CalculationChoice.allCases) { Text($0.title).tag($0) }
                }
                Toggle("العصر حسب المذهب الحنفي", isOn: $model.preferences.hanafi)
                Toggle("سُبع الليل عند خطوط العرض العالية", isOn: $model.preferences.highLatitudeSeventh)
                Toggle("زيادة عشاء رمضان 30 دقيقة — أم القرى", isOn: $model.preferences.ramadanIshaExtension)
                Text("المواقيت حسابية. طابق الطريقة مع الجهة المحلية. تحديد رمضان هنا حسب تقويم أم القرى، ويمكن تعطيل الزيادة عند اختلاف الإعلان المحلي.").font(.caption).foregroundStyle(.secondary)
            }
            Section("تنبيهات الصلاة") {
                Toggle("عند الأذان", isOn: $model.preferences.adhanAlerts)
                Toggle("قبل الإقامة", isOn: $model.preferences.iqamaAlerts)
                Stepper("قبل الإقامة بـ \(model.preferences.iqamaLeadMinutes) دقائق", value: $model.preferences.iqamaLeadMinutes, in: 1...30)
                Button("تفعيل إذن الإشعارات") { Task { await model.requestAlerts() } }
                if !model.notificationMessage.isEmpty { Text(model.notificationMessage).font(.caption).foregroundStyle(.secondary) }
                Text("التنبيه الحالي بصوت النظام. صوت الأذان المخصص يتطلب ملفًا مرخصًا أقصر من 30 ثانية. وضع الصامت والتركيز قد يؤثران على التنبيه.").font(.caption).foregroundStyle(.secondary)
            }
            Section("إقامة مسجدك") {
                ForEach(PrayerName.allCases) { prayer in
                    NavigationLink(prayer.title) { IqamaEditor(prayer: prayer) }
                }
                Text("هذه أوقاتك المخصصة، وليست مواعيد منشورة من المسجد. توقيت خطبة وصلاة الجمعة لا يُستنتج من وقت الظهر.").font(.caption).foregroundStyle(.secondary)
            }
            Section("القراءة والمظهر") {
                Slider(value: $model.preferences.readerSize, in: 22...48, step: 2) { Text("حجم خط المصحف") }
                Text("حجم خط القرآن: \(Int(model.preferences.readerSize))").font(.caption)
                Text("يتبع المظهر الفاتح والداكن إعدادات الجهاز.").font(.caption).foregroundStyle(.secondary)
            }
            Section("المصادر والخصوصية") {
                Link("مصدر القرآن والخط: QuranEnc", destination: URL(string: "https://quranenc.com/ar/home/api")!)
                Link("حساب الصلاة: Adhan Swift", destination: URL(string: "https://github.com/batoulapps/adhan-swift")!)
                Text("لا حساب مستخدم ولا إعلانات أو أدوات تحليل. تبقى إعداداتك وموقع الحساب على الجهاز. تحديد اسم المدينة يستخدم خدمة Apple الجغرافية، والتحقق الاختياري من القرآن يتصل بـQuranEnc.").font(.caption).foregroundStyle(.secondary)
                Text("سَكينة · \(Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "") (\(Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? ""))").font(.caption)
            }
        }.navigationTitle("الإعدادات")
            .onChange(of: model.preferences) { _, _ in model.refresh() }
    }
}

struct IqamaEditor: View {
    @EnvironmentObject private var model: AppModel
    let prayer: PrayerName
    private var rule: Binding<IqamaRule> {
        Binding(get: { model.preferences.rule(for: prayer) }, set: { model.preferences.iqama[prayer.rawValue] = $0 })
    }
    private var adjustment: Binding<Int> {
        Binding(get: { model.preferences.adjustments[prayer.rawValue] ?? 0 }, set: { model.preferences.adjustments[prayer.rawValue] = $0 })
    }
    var body: some View {
        Form {
            Section("وقت الإقامة المخصص") {
                Toggle("وقت ثابت يوميًا", isOn: rule.fixed)
                if rule.wrappedValue.fixed {
                    Stepper("الساعة: \(rule.wrappedValue.hour)", value: rule.hour, in: 0...23)
                    Stepper("الدقيقة: \(rule.wrappedValue.minute)", value: rule.minute, in: 0...59)
                } else {
                    Stepper("بعد الأذان بـ \(rule.wrappedValue.delayMinutes) دقيقة", value: rule.delayMinutes, in: 1...180)
                }
                Text("يُخفى الموعد ويُلغى تنبيهه إذا وقع قبل الأذان أو بعد الصلاة التالية. وقت العشاء الثابت يستخدم تاريخ أذان العشاء؛ استخدم التأخير النسبي للإقامة بعد منتصف الليل.").font(.caption).foregroundStyle(.secondary)
            }
            Section("تصحيح وقت الأذان") {
                Stepper("التعديل: \(adjustment.wrappedValue) دقيقة", value: adjustment, in: -30...30)
                Text("استخدمه عند وجود فرق ثابت موثق عن توقيت الجهة المحلية.").font(.caption).foregroundStyle(.secondary)
            }
        }.navigationTitle("إقامة \(prayer.title)")
            .onDisappear { model.refresh() }
    }
}

struct PlacePicker: View {
    @EnvironmentObject private var model: AppModel
    @StateObject private var location = LocationService()
    @Environment(\.dismiss) private var dismiss
    let isOnboarding: Bool
    @State private var name = ""
    @State private var latitude = ""
    @State private var longitude = ""
    @State private var zone = "Asia/Riyadh"
    @State private var error: String?
    init(isOnboarding: Bool) {
        self.isOnboarding = isOnboarding
    }
    var body: some View {
        Form {
            if isOnboarding {
                Section {
                    Text("عبادتك، في مساحة هادئة.").font(.title2.bold())
                    Text("حدد موقع الحساب، ثم اختر طريقة الصلاة المناسبة لمدينتك. الإقامة تضبطها لمسجدك من الإعدادات.")
                }
            }
            Section {
                Button {
                    location.onResolved = { place in model.applyPlace(place); dismiss() }
                    location.request()
                } label: { Label(location.isLoading ? "جارٍ تحديد الموقع…" : "استخدم موقعي الحالي", systemImage: "location.fill") }.disabled(location.isLoading)
                if !location.message.isEmpty { Text(location.message).font(.caption).foregroundStyle(.secondary) }
            }
            Section("مدن سريعة") {
                ForEach(Place.presets) { place in
                    Button { model.applyPlace(place); dismiss() } label: {
                        HStack { Text(place.name); Spacer(); Text(place.timeZoneID).font(.caption).foregroundStyle(.secondary) }
                    }
                }
            }
            Section("أي موقع حول العالم") {
                TextField("اسم الموقع", text: $name)
                TextField("خط العرض، مثل 24.7136", text: $latitude).keyboardType(.numbersAndPunctuation).environment(\.layoutDirection, .leftToRight)
                TextField("خط الطول، مثل 46.6753", text: $longitude).keyboardType(.numbersAndPunctuation).environment(\.layoutDirection, .leftToRight)
                Picker("المنطقة الزمنية", selection: $zone) { ForEach(TimeZone.knownTimeZoneIdentifiers, id: \.self) { Text($0).tag($0) } }.pickerStyle(.navigationLink)
                Button("اعتماد الموقع") {
                    guard let lat = Double(latitude), let lon = Double(longitude), !name.trimmingCharacters(in: .whitespaces).isEmpty else {
                        error = "اكتب اسم الموقع والإحداثيات بالأرقام الإنجليزية."; return
                    }
                    let place = Place(name: name, latitude: lat, longitude: lon, timeZoneID: zone)
                    guard place.isValid else { error = "الإحداثيات أو المنطقة الزمنية غير صحيحة."; return }
                    model.applyPlace(place); dismiss()
                }
                if let error { Text(error).font(.caption).foregroundStyle(.red) }
            }
        }.navigationTitle(isOnboarding ? "أهلًا بك في سَكينة" : "موقع الصلاة")
            .toolbar { if isOnboarding { Button("لاحقًا") { dismiss() } } }
    }
}
