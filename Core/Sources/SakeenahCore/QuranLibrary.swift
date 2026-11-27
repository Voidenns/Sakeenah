import Foundation

public struct Surah: Codable, Identifiable, Hashable {
    public let id: Int
    public let name: String
    public let count: Int
}

public struct Ayah: Codable, Identifiable, Equatable {
    public let id: Int
    public let surah: Int
    public let number: Int
    public let text: String
}

public struct QuranLibrary {
    public let surahs: [Surah]
    public let ayahs: [Ayah]
    public init() throws {
        surahs = try Self.read("surahs", as: [Surah].self)
        ayahs = try Self.read("quran", as: [Ayah].self)
        guard surahs.count == 114, ayahs.count == 6236,
              surahs.reduce(0, { $0 + $1.count }) == 6236 else { throw QuranError.invalidContent }
        for surah in surahs {
            let verses = ayahs.filter { $0.surah == surah.id }
            guard verses.count == surah.count,
                  verses.map(\.number) == Array(1...surah.count),
                  verses.allSatisfy({ !$0.text.isEmpty }) else { throw QuranError.invalidContent }
        }
    }
    public func verses(in surah: Int) -> [Ayah] { ayahs.filter { $0.surah == surah } }
    private static func read<T: Decodable>(_ name: String, as type: T.Type) throws -> T {
        guard let url = Bundle.module.url(forResource: name, withExtension: "json") else { throw QuranError.missingResource }
        return try JSONDecoder().decode(type, from: Data(contentsOf: url))
    }
    public static func searchKey(_ text: String) -> String {
        let letters = text.unicodeScalars.filter { !CharacterSet.nonBaseCharacters.contains($0) }
        return String(String.UnicodeScalarView(letters))
            .replacingOccurrences(of: "أ", with: "ا").replacingOccurrences(of: "إ", with: "ا")
            .replacingOccurrences(of: "آ", with: "ا").replacingOccurrences(of: "ٱ", with: "ا")
            .replacingOccurrences(of: "ى", with: "ي").replacingOccurrences(of: "ـ", with: "")
            .lowercased()
    }
}

public enum QuranError: LocalizedError {
    case invalidContent, missingResource, http(Int), sourceMismatch
    public var errorDescription: String? {
        switch self {
        case .invalidContent: return "تعذر التحقق من اكتمال بيانات المصحف."
        case .missingResource: return "ملفات المصحف غير مكتملة. أعد بناء المشروع بعد استيراد الحزمة."
        case .http(let status): return "المصدر غير متاح حاليًا (\(status)). النسخة المحلية متاحة."
        case .sourceMismatch: return "تختلف نسخة المصدر عن الحزمة المعتمدة. بقي النص المحلي دون تغيير لحين المراجعة."
        }
    }
}

public actor QuranAPI {
    private struct Response: Decodable {
        let result: [Verse]
        struct Verse: Decodable {
            let id: String
            let sura: String
            let aya: String
            let arabic_text: String
        }
    }
    public init() {}
    // The shipped text/font pair stays authoritative. Remote text is never silently substituted.
    public func verify(surah: Int, against bundled: [Ayah]) async throws {
        guard (1...114).contains(surah) else { throw QuranError.invalidContent }
        let url = URL(string: "https://quranenc.com/api/v1/translation/sura/english_saheeh/\(surah)")!
        var request = URLRequest(url: url)
        request.timeoutInterval = 20
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        let (data, response) = try await URLSession.shared.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard status == 200 else { throw QuranError.http(status) }
        guard data.count < 3_000_000 else { throw QuranError.invalidContent }
        let remote = try JSONDecoder().decode(Response.self, from: data).result
        guard remote.count == bundled.count else { throw QuranError.sourceMismatch }
        for (a, b) in zip(remote, bundled) {
            guard Int(a.id) == b.id, Int(a.sura) == surah, Int(a.aya) == b.number,
                  a.arabic_text == b.text else { throw QuranError.sourceMismatch }
        }
    }
}
