import Foundation
import Vision

/// Vlákno ze složení na štítku.
enum Fiber: CaseIterable {
    case cotton, linen, wool, cashmere, silk, viscose, polyester, polyamide, acrylic, elastane, leather, down

    var name: String {
        switch self {
        case .cotton: L("bavlna", "cotton")
        case .linen: L("len", "linen")
        case .wool: L("vlna", "wool")
        case .cashmere: L("kašmír", "cashmere")
        case .silk: L("hedvábí", "silk")
        case .viscose: L("viskóza", "viscose")
        case .polyester: L("polyester", "polyester")
        case .polyamide: L("polyamid", "polyamide")
        case .acrylic: L("akryl", "acrylic")
        case .elastane: L("elastan", "elastane")
        case .leather: L("kůže", "leather")
        case .down: L("peří", "down")
        }
    }

    var material: Material {
        switch self {
        case .cotton: .cotton
        case .linen: .linen
        case .wool: .wool
        case .cashmere: .cashmere
        case .silk: .silk
        case .viscose: .viscose
        case .polyester: .polyester
        case .polyamide: .polyamide
        case .acrylic: .acrylic
        case .elastane: .elastaneBlend
        case .leather: .leather
        case .down: .down
        }
    }

    /// Názvy vlákna v jazycích, které se na štítcích v Česku objevují (bez diakritiky, malými písmeny).
    var words: [String] {
        switch self {
        case .cotton: ["bavlna", "bavlny", "cotton", "baumwolle", "coton", "algodon", "cotone", "bawelna", "katoen"]
        case .linen: ["len", "lnu", "linen", "leinen", "lin", "lino"]
        case .wool: ["vlna", "vlny", "wool", "wolle", "schurwolle", "laine", "lana", "merino", "welna"]
        case .cashmere: ["kasmir", "cashmere", "kaschmir", "cachemire"]
        case .silk: ["hedvabi", "silk", "seide", "soie", "seta", "jedwab"]
        case .viscose: ["viskoza", "viscose", "viskose", "viscosa", "rayon", "modal", "lyocell", "tencel", "wiskoza"]
        case .polyester: ["polyester", "poliester"]
        case .polyamide: ["polyamid", "polyamide", "nylon", "poliammide", "poliamida", "poliamid"]
        case .acrylic: ["akryl", "acrylic", "acryl", "acrylique", "acrilico"]
        case .elastane: ["elastan", "elastane", "elasthan", "spandex", "lycra", "elastano"]
        case .leather: ["kuze", "leather", "leder", "cuir", "pelle"]
        case .down: ["peri", "down", "daunen", "duvet", "piumino"]
        }
    }
}

/// Text vyčtený ze štítku vestavěným rozpoznáváním textu iOS: složení a slovní pokyny.
struct LabelText {
    struct Component: Hashable {
        let fiber: Fiber
        let percent: Int?
    }

    let composition: [Component]
    /// Pokyny vyčtené ze slov, jako názvy tříd symbolů (např. "DN_tumble_dry").
    let careLabels: [String]

    static let empty = LabelText(composition: [], careLabels: [])

    var isEmpty: Bool { composition.isEmpty && careLabels.isEmpty }

    /// Materiál, podle kterého se řídí doporučení: vlákno s největším podílem.
    var mainMaterial: Material? {
        composition.max { ($0.percent ?? 0) < ($1.percent ?? 0) }?.fiber.material
    }

    var compositionText: String {
        composition.map { component in
            component.percent.map { "\($0) % \(component.fiber.name)" } ?? component.fiber.name
        }.joined(separator: ", ")
    }

    static func read(_ image: CGImage) async -> LabelText {
        await Task.detached(priority: .userInitiated) {
            let request = VNRecognizeTextRequest()
            request.recognitionLevel = .accurate
            request.recognitionLanguages = ["cs-CZ", "en-US", "de-DE", "fr-FR", "it-IT", "es-ES", "pl-PL"]
            request.usesLanguageCorrection = true
            try? VNImageRequestHandler(cgImage: image).perform([request])
            let lines = (request.results ?? []).compactMap { $0.topCandidates(1).first?.string }
            return parse(lines)
        }.value
    }

    static func parse(_ lines: [String]) -> LabelText {
        let folded = lines.map {
            $0.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "cs_CZ")).lowercased()
        }

        // Složení: název vlákna a procento hned před ním nebo za ním („100 % cotton“, „bavlna 95%“).
        var composition: [Component] = []
        let liningWords = ["lining", "podsivka", "podsivky", "futter", "doublure", "fodera", "forro", "pocket", "kapsy"]
        for line in folded {
            // Podšívka a kapsy neurčují, jak se kus pere.
            if liningWords.contains(where: { line.contains($0) }) { continue }
            let tokens = line.split(whereSeparator: { !$0.isLetter && !$0.isNumber && $0 != "%" }).map(String.init)
            for (index, token) in tokens.enumerated() {
                guard let fiber = Fiber.allCases.first(where: { $0.words.contains(token) }),
                      !composition.contains(where: { $0.fiber == fiber }) else { continue }
                let nearby = [index - 1, index - 2, index + 1, index + 2].filter { tokens.indices.contains($0) }.map { tokens[$0] }
                let percent = nearby.lazy.compactMap { Int($0.replacingOccurrences(of: "%", with: "")) }.first { (1...100).contains($0) }
                // Samotné slovo bez procenta bereme jen u jednoznačných názvů, „len“ nebo „down“ bývají i jinde.
                if percent == nil, ["len", "lin", "down", "lana", "seta", "peri"].contains(token) { continue }
                composition.append(Component(fiber: fiber, percent: percent))
            }
        }

        // Slovní pokyny. Zápory kontrolujeme dřív, aby „do not dry clean“ nevyšlo jako „dry clean“.
        let text = folded.joined(separator: " ")
        var labels: [String] = []
        func has(_ phrases: [String]) -> Bool { phrases.contains { text.contains($0) } }
        if has(["do not tumble dry", "nesusit v susicce", "nesusit v bubnove", "nicht im trockner", "ne pas secher en machine"]) {
            labels.append("DN_tumble_dry")
        } else if has(["tumble dry low", "susicka na nizkou"]) {
            labels.append("tumble_dry_low")
        }
        if has(["do not bleach", "nebelit", "nicht bleichen", "ne pas blanchir"]) { labels.append("DN_bleach") }
        if has(["do not iron", "nezehlit", "nicht bugeln", "ne pas repasser"]) {
            labels.append("DN_iron")
        } else if has(["cool iron", "iron low", "zehlit pri nizke teplote"]) {
            labels.append("iron_low")
        }
        if has(["do not dry clean", "necistit chemicky", "nicht chemisch reinigen"]) {
            labels.append("DN_dry_clean")
        } else if has(["dry clean only", "pouze chemicke cisteni", "nur chemisch reinigen"]) {
            labels.append("dry_clean")
        }
        if has(["do not wash", "neprat", "nicht waschen"]) {
            labels.append("DN_wash")
        } else if has(["hand wash", "rucni prani", "prat rucne", "handwasche"]) {
            labels.append("hand_wash")
        } else if has(["wash cold", "cold wash", "prat ve studene"]) {
            labels.append("30C")
        } else if let match = text.range(of: #"(wash|prat|prani|waschen)[^0-9]{0,15}(30|40|60|95)"#, options: .regularExpression) {
            let temperature = text[match].suffix(2)
            labels.append("\(temperature)C")
        }
        if has(["dry flat", "susit naplocho", "susit nalezato"]) { labels.append("dry_flat") }
        if has(["line dry", "susit na snure"]) { labels.append("line_dry") }

        return LabelText(composition: composition, careLabels: labels)
    }
}
