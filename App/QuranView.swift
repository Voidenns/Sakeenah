import SwiftUI
import SakeenahCore

struct QuranView: View {
    @EnvironmentObject private var model: AppModel
    @State private var query = ""
    var body: some View {
        Group {
            if let library = model.quran {
                List {
                    if query.isEmpty, let mark = model.reading,
                       let surah = library.surahs.first(where: { $0.id == mark.surah }) {
                        Section {
                            NavigationLink { ReaderView(surah: surah, initialAyah: mark.ayah) } label: {
                                Label("أكمل: \(surah.name) · الآية \(mark.ayah)", systemImage: "bookmark.fill").foregroundStyle(Theme.accent)
                            }
                        }
                    }
                    Section("السور") {
                        ForEach(library.surahs.filter { query.isEmpty || QuranLibrary.searchKey($0.name).contains(QuranLibrary.searchKey(query)) || String($0.id) == query }) { surah in
                            NavigationLink { ReaderView(surah: surah) } label: {
                                HStack(spacing: 16) {
                                    Text("\(surah.id)").font(.caption.bold()).foregroundStyle(Theme.accent)
                                        .frame(width: 40, height: 40).background(Theme.accent.opacity(0.08), in: RoundedRectangle(cornerRadius: 12))
                                    Text(surah.name).font(.title3)
                                    Spacer()
                                    Text("\(surah.count) آية").font(.caption).foregroundStyle(.secondary)
                                }.padding(.vertical, 4)
                            }
                        }
                    }
                    if query.count >= 2 {
                        Section("الآيات — أول 40 نتيجة") {
                            ForEach(Array(library.ayahs.filter { QuranLibrary.searchKey($0.text).contains(QuranLibrary.searchKey(query)) }.prefix(40))) { ayah in
                                if let surah = library.surahs.first(where: { $0.id == ayah.surah }) {
                                    NavigationLink { ReaderView(surah: surah, initialAyah: ayah.number) } label: {
                                        VStack(alignment: .leading, spacing: 8) {
                                            Text(ayah.text).font(Theme.quranFont(size: 24)).lineLimit(3)
                                            Text("\(surah.name): \(ayah.number)").font(.caption).foregroundStyle(.secondary)
                                        }
                                    }
                                }
                            }
                        }
                    }
                    Section {
                        Text("النص: مصحف حفص، حزمة Hafs v20 عبر QuranEnc. عرض آيات متتابعة؛ لا يمثل تخطيط صفحات مصحف المدينة.").font(.caption).foregroundStyle(.secondary)
                    }
                }.searchable(text: $query, prompt: "ابحث عن سورة أو آية")
            } else {
                ContentUnavailableView("تعذر فتح المصحف", systemImage: "book.closed", description: Text(model.quranLoadError ?? "أعد تثبيت ملفات المحتوى."))
            }
        }.navigationTitle("القرآن الكريم")
    }
}

struct ReaderView: View {
    @EnvironmentObject private var model: AppModel
    let surah: Surah
    var initialAyah: Int = 1
    @State private var verifying = false
    @State private var status: String?
    private let api = QuranAPI()
    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    VStack(spacing: 12) {
                        Text("سورة \(surah.name)").font(.title.bold())
                        Text("\(surah.count) آية · حفص عن عاصم").font(.caption).foregroundStyle(.secondary)
                    }.frame(maxWidth: .infinity).padding(30)
                    ForEach(verses) { ayah in
                        VStack(alignment: .leading, spacing: 16) {
                            Text(ayah.text).font(Theme.quranFont(size: model.preferences.readerSize))
                                .lineSpacing(18).frame(maxWidth: .infinity, alignment: .leading)
                                .textSelection(.enabled)
                            HStack {
                                Text("\(ayah.number)").font(.caption).foregroundStyle(Theme.accent)
                                Spacer()
                                Button {
                                    model.saveReading(surah: surah.id, ayah: ayah.number)
                                    UISelectionFeedbackGenerator().selectionChanged()
                                } label: {
                                    Label(model.reading == ReadingMark(surah: surah.id, ayah: ayah.number) ? "موضع المتابعة" : "تابع من هنا",
                                        systemImage: model.reading == ReadingMark(surah: surah.id, ayah: ayah.number) ? "bookmark.fill" : "bookmark")
                                        .font(.caption)
                                }.frame(minHeight: 44)
                            }
                        }.padding(24).id(ayah.number)
                        Divider().padding(.horizontal, 24)
                    }
                }
            }.background(Theme.surface)
                .onAppear { proxy.scrollTo(initialAyah, anchor: .top) }
        }
        .navigationTitle(surah.name).navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button("تكبير الخط", systemImage: "textformat.size.larger") { model.preferences.readerSize = min(48, model.preferences.readerSize + 2); model.refresh() }
                    Button("تصغير الخط", systemImage: "textformat.size.smaller") { model.preferences.readerSize = max(22, model.preferences.readerSize - 2); model.refresh() }
                    Button("تحقق من المصدر عبر الإنترنت", systemImage: "checkmark.shield") { verify() }.disabled(verifying)
                    Link("المصدر: QuranEnc", destination: URL(string: "https://quranenc.com/ar/home/api")!)
                } label: { Image(systemName: verifying ? "hourglass" : "textformat.size") }
            }
        }
        .alert("التحقق من المصدر", isPresented: Binding(get: { status != nil }, set: { if !$0 { status = nil } })) {
            Button("حسنًا", role: .cancel) { status = nil }
        } message: { Text(status ?? "") }
    }
    private var verses: [Ayah] { model.quran?.verses(in: surah.id) ?? [] }
    private func verify() {
        verifying = true
        Task {
            defer { verifying = false }
            do {
                try await api.verify(surah: surah.id, against: verses)
                status = "تطابقت آيات السورة مع بيانات QuranEnc. النسخة المحلية متاحة دون إنترنت."
            } catch { status = error.localizedDescription }
        }
    }
}
