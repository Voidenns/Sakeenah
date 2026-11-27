import SwiftUI
import UIKit

enum Theme {
    static let accent = Color(red: 0.16, green: 0.43, blue: 0.35)
    static let gold = Color(red: 0.79, green: 0.65, blue: 0.39)
    static let forest = Color(red: 0.04, green: 0.19, blue: 0.16)
    static let background = Color(uiColor: .systemGroupedBackground)
    static let surface = Color(uiColor: .secondarySystemGroupedBackground)
    private static let quranFontName: String? = {
        guard let url = Bundle.main.url(forResource: "Hafs_20", withExtension: "ttf"),
              let provider = CGDataProvider(url: url as CFURL), let font = CGFont(provider),
              let name = font.postScriptName else { return nil }
        return name as String
    }()
    static func quranFont(size: CGFloat) -> Font {
        guard let name = quranFontName else { return .system(size: size, design: .serif) }
        return .custom(name, size: size, relativeTo: .title)
    }
}

struct Surface<Content: View>: View {
    @ViewBuilder let content: Content
    var body: some View {
        VStack(alignment: .leading, spacing: 10) { content }.padding(20).frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.surface, in: RoundedRectangle(cornerRadius: 24))
    }
}

struct SectionTitle: View {
    let title: String
    let caption: String
    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title).font(.title2.bold())
            Text(caption).font(.subheadline).foregroundStyle(.secondary)
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
}
