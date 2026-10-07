import Foundation

/// Dvojjazyčný text. Aplikace je česky pro češtinu a slovenštinu, jinak anglicky.
struct Loc: Hashable {
    let cs: String
    let en: String

    static let isCzech: Bool = {
        let language = Locale.preferredLanguages.first ?? "en"
        return language.hasPrefix("cs") || language.hasPrefix("sk")
    }()

    var text: String { Self.isCzech ? cs : en }
}

func L(_ cs: String, _ en: String) -> String {
    Loc(cs: cs, en: en).text
}
