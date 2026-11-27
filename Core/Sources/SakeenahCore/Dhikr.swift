import Foundation

public enum DhikrCategory: String, Codable, CaseIterable, Identifiable {
    case morning = "الصباح", evening = "المساء", afterPrayer = "بعد الصلاة", sleep = "النوم والاستيقاظ"
    case daily = "أذكار اليوم", supplication = "أدعية جامعة", quran = "أدعية قرآنية"
    public var id: String { rawValue }
    public var symbol: String {
        switch self {
        case .morning: return "sunrise"
        case .evening: return "sunset"
        case .afterPrayer: return "sparkles"
        case .sleep: return "moon.stars"
        case .daily: return "leaf"
        case .supplication: return "hands.sparkles"
        case .quran: return "book.closed"
        }
    }
}

public struct Dhikr: Codable, Identifiable {
    public let id: String
    public let category: DhikrCategory
    public let title: String
    public let text: String
    /// nil means open repetition: the app does not invent a prescribed count.
    public let repetitions: Int?
    public let reference: String
    public let sourceURL: String

    public static let library: [Dhikr] = [
        .init(id: "morning-tasbih", category: .morning, title: "تسبيح الصباح", text: "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ", repetitions: 100, reference: "صحيح مسلم 2692", sourceURL: "https://sunnah.com/muslim:2692"),
        .init(id: "evening-tasbih", category: .evening, title: "تسبيح المساء", text: "سُبْحَانَ اللَّهِ وَبِحَمْدِهِ", repetitions: 100, reference: "صحيح مسلم 2692", sourceURL: "https://sunnah.com/muslim:2692"),
        .init(id: "after-istighfar", category: .afterPrayer, title: "الاستغفار", text: "أَسْتَغْفِرُ اللَّهَ", repetitions: 3, reference: "صحيح مسلم 591", sourceURL: "https://sunnah.com/muslim:591"),
        .init(id: "after-salam", category: .afterPrayer, title: "اللهم أنت السلام", text: "اللَّهُمَّ أَنْتَ السَّلَامُ وَمِنْكَ السَّلَامُ تَبَارَكْتَ ذَا الْجَلَالِ وَالْإِكْرَامِ", repetitions: 1, reference: "صحيح مسلم 591", sourceURL: "https://sunnah.com/muslim:591"),
        .init(id: "after-subhan", category: .afterPrayer, title: "التسبيح", text: "سُبْحَانَ اللَّهِ", repetitions: 33, reference: "صحيح مسلم 597", sourceURL: "https://sunnah.com/muslim:597a"),
        .init(id: "after-hamd", category: .afterPrayer, title: "التحميد", text: "الْحَمْدُ لِلَّهِ", repetitions: 33, reference: "صحيح مسلم 597", sourceURL: "https://sunnah.com/muslim:597a"),
        .init(id: "after-takbir", category: .afterPrayer, title: "التكبير", text: "اللَّهُ أَكْبَرُ", repetitions: 33, reference: "صحيح مسلم 597", sourceURL: "https://sunnah.com/muslim:597a"),
        .init(id: "sleep", category: .sleep, title: "عند النوم", text: "بِاسْمِكَ اللَّهُمَّ أَمُوتُ وَأَحْيَا", repetitions: 1, reference: "صحيح البخاري 6324", sourceURL: "https://sunnah.com/bukhari:6324"),
        .init(id: "wake", category: .sleep, title: "عند الاستيقاظ", text: "الْحَمْدُ لِلَّهِ الَّذِي أَحْيَانَا بَعْدَ مَا أَمَاتَنَا وَإِلَيْهِ النُّشُورُ", repetitions: 1, reference: "صحيح البخاري 6324", sourceURL: "https://sunnah.com/bukhari:6324"),
        .init(id: "daily-tasbih", category: .daily, title: "كلمتان خفيفتان", text: "سُبْحَانَ اللَّهِ الْعَظِيمِ، سُبْحَانَ اللَّهِ وَبِحَمْدِهِ", repetitions: nil, reference: "صحيح البخاري 6406", sourceURL: "https://sunnah.com/bukhari:6406"),
        .init(id: "daily-four", category: .daily, title: "ذكر جامع", text: "سُبْحَانَ اللَّهِ وَالْحَمْدُ لِلَّهِ وَلَا إِلَهَ إِلَّا اللَّهُ وَاللَّهُ أَكْبَرُ", repetitions: nil, reference: "صحيح مسلم 2695", sourceURL: "https://sunnah.com/muslim:2695"),
        .init(id: "meal", category: .daily, title: "قبل الطعام", text: "بِسْمِ اللَّهِ", repetitions: 1, reference: "صحيح البخاري 5376", sourceURL: "https://sunnah.com/bukhari:5376"),
        .init(id: "bathroom", category: .daily, title: "دخول الخلاء", text: "اللَّهُمَّ إِنِّي أَعُوذُ بِكَ مِنَ الْخُبُثِ وَالْخَبَائِثِ", repetitions: 1, reference: "صحيح البخاري 6322", sourceURL: "https://sunnah.com/bukhari:6322"),
        .init(id: "mosque-in", category: .daily, title: "دخول المسجد", text: "اللَّهُمَّ افْتَحْ لِي أَبْوَابَ رَحْمَتِكَ", repetitions: 1, reference: "صحيح مسلم 713", sourceURL: "https://sunnah.com/muslim:713"),
        .init(id: "mosque-out", category: .daily, title: "الخروج من المسجد", text: "اللَّهُمَّ إِنِّي أَسْأَلُكَ مِنْ فَضْلِكَ", repetitions: 1, reference: "صحيح مسلم 713", sourceURL: "https://sunnah.com/muslim:713"),
        .init(id: "guidance", category: .supplication, title: "الهدى والتقى", text: "اللَّهُمَّ إِنِّي أَسْأَلُكَ الْهُدَى وَالتُّقَى وَالْعَفَافَ وَالْغِنَى", repetitions: nil, reference: "صحيح مسلم 2721", sourceURL: "https://sunnah.com/muslim:2721"),
        .init(id: "steadfast", category: .supplication, title: "الهداية والسداد", text: "اللَّهُمَّ اهْدِنِي وَسَدِّدْنِي", repetitions: nil, reference: "صحيح مسلم 2725", sourceURL: "https://sunnah.com/muslim:2725a"),
        .init(id: "forgiveness", category: .supplication, title: "المغفرة والعافية", text: "اللَّهُمَّ اغْفِرْ لِي وَارْحَمْنِي وَاهْدِنِي وَعَافِنِي وَارْزُقْنِي", repetitions: nil, reference: "صحيح مسلم 2697", sourceURL: "https://sunnah.com/muslim:2697b"),
        .init(id: "quran-good", category: .quran, title: "خير الدنيا والآخرة", text: "رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الْآخِرَةِ حَسَنَةً وَقِنَا عَذَابَ النَّارِ", repetitions: nil, reference: "البقرة: 201 — موضع الدعاء من الآية", sourceURL: "https://quranenc.com/ar/browse/arabic_moyassar/2#201"),
        .init(id: "quran-knowledge", category: .quran, title: "طلب العلم", text: "رَبِّ زِدْنِي عِلْمًا", repetitions: nil, reference: "طه: 114 — موضع الدعاء من الآية", sourceURL: "https://quranenc.com/ar/browse/arabic_moyassar/20#114"),
        .init(id: "quran-forgive", category: .quran, title: "دعاء لوالديك", text: "رَبَّنَا اغْفِرْ لِي وَلِوَالِدَيَّ وَلِلْمُؤْمِنِينَ يَوْمَ يَقُومُ الْحِسَابُ", repetitions: nil, reference: "إبراهيم: 41", sourceURL: "https://quranenc.com/ar/browse/arabic_moyassar/14#41")
    ]

    public static func rotating(at date: Date) -> Dhikr {
        let items = library.filter { $0.category == .daily || $0.category == .supplication }
        let index = Int(date.timeIntervalSince1970 / (6 * 3600))
        return items[((index % items.count) + items.count) % items.count]
    }
}
