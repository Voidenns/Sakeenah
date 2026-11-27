import SwiftUI
import SakeenahCore

struct AdhkarView: View {
    @EnvironmentObject private var model: AppModel
    @State private var query = ""
    @State private var favoritesOnly = false
    var body: some View {
        List {
            Section {
                Toggle("المفضلة فقط", isOn: $favoritesOnly)
                Text("مجموعة البداية: \(Dhikr.library.count) ذكرًا ودعاءً موثقًا. افتح الذكر لعرض المصدر والعدّاد.")
                    .font(.caption).foregroundStyle(.secondary)
            }
            ForEach(DhikrCategory.allCases) { category in
                let items = Dhikr.library.filter {
                    $0.category == category && (!favoritesOnly || model.favorites.contains($0.id)) &&
                    (query.isEmpty || QuranLibrary.searchKey($0.text + $0.title).contains(QuranLibrary.searchKey(query)))
                }
                if !items.isEmpty {
                    Section {
                        ForEach(items) { item in
                            NavigationLink { DhikrDetail(item: item) } label: {
                                HStack {
                                    Image(systemName: category.symbol).foregroundStyle(Theme.accent).frame(width: 30)
                                    VStack(alignment: .leading, spacing: 5) {
                                        Text(item.title).font(.headline)
                                        Text(item.reference).font(.caption).foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    if model.favorites.contains(item.id) { Image(systemName: "heart.fill").foregroundStyle(Theme.gold) }
                                }.padding(.vertical, 6)
                            }
                        }
                    } header: { Text(category.rawValue) }
                }
            }
        }.navigationTitle("الأذكار والأدعية").searchable(text: $query, prompt: "ابحث في الأذكار")
    }
}

struct DhikrDetail: View {
    @EnvironmentObject private var model: AppModel
    let item: Dhikr
    @State private var count = 0
    @State private var askReset = false
    var body: some View {
        ScrollView {
            VStack(spacing: 28) {
                Text(item.category.rawValue).font(.caption.bold()).foregroundStyle(Theme.accent)
                Text(item.text).font(.system(size: 29, weight: .regular, design: .serif))
                    .lineSpacing(16).multilineTextAlignment(.center).padding(.vertical, 20).textSelection(.enabled)
                Text(item.reference).font(.caption).foregroundStyle(.secondary)
                Button {
                    guard item.repetitions.map({ count < $0 }) ?? true else { return }
                    count += 1
                    SharedStore.save(count, key: counterKey)
                    if count == item.repetitions { UINotificationFeedbackGenerator().notificationOccurred(.success) }
                    else { UISelectionFeedbackGenerator().selectionChanged() }
                } label: {
                    VStack(spacing: 8) {
                        Text("\(count)").font(.system(size: 64, weight: .light, design: .rounded)).monospacedDigit()
                        Text(item.repetitions.map { count >= $0 ? "اكتمل الذكر" : "من \($0) · اضغط للعدّ" } ?? "اضغط للعدّ · ذكر مطلق").font(.caption)
                    }.foregroundStyle(.white).frame(width: 220, height: 220)
                        .background(Theme.forest, in: Circle())
                        .overlay(Circle().stroke(Theme.gold.opacity(0.6), lineWidth: 3).padding(8))
                }.buttonStyle(.plain)
                    .accessibilityLabel("عداد الذكر: \(count)")
                    .accessibilityHint("اضغط لزيادة العدد بمقدار واحد")
                if let target = item.repetitions {
                    ProgressView(value: Double(min(count, target)), total: Double(target)).padding(.horizontal, 30)
                } else { Text("لم نحدد عددًا شرعيًا لهذا الدعاء.").font(.caption).foregroundStyle(.secondary) }
                HStack(spacing: 22) {
                    Button("إعادة العداد", systemImage: "arrow.counterclockwise") { askReset = true }
                    Link("المصدر", destination: URL(string: item.sourceURL)!)
                }.font(.subheadline).frame(minHeight: 44)
            }.padding(24)
        }.background(Theme.background).navigationTitle(item.title).navigationBarTitleDisplayMode(.inline)
            .onAppear { count = SharedStore.load(Int.self, key: counterKey) ?? 0 }
            .toolbar {
                Button { model.toggleFavorite(item.id) } label: { Image(systemName: model.favorites.contains(item.id) ? "heart.fill" : "heart") }
                    .accessibilityLabel("إضافة أو إزالة من المفضلة")
            }
            .confirmationDialog("بدء جلسة ذكر جديدة؟", isPresented: $askReset, titleVisibility: .visible) {
                Button("إعادة العداد إلى الصفر") { count = 0; SharedStore.save(count, key: counterKey) }
            }
    }
    private var counterKey: String { "dhikr.session.\(item.id)" }
}
