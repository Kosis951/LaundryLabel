import Foundation

/// Převede nalezené symboly na pokyny k údržbě.
struct LabelAnalysis {
    let detections: [Detection]
    let sections: [CareSection]
    let tips: [String]

    var isEmpty: Bool { detections.isEmpty }

    init(detections: [Detection]) {
        // V každé skupině (praní, bělení…) může platit jen jeden symbol: bereme ten nejjistější.
        var bestByGroup: [String: (detection: Detection, info: SymbolInfo)] = [:]
        for detection in detections {
            guard let info = SymbolCatalog.info(for: detection.label) else { continue }
            if let current = bestByGroup[info.group], current.detection.confidence >= detection.confidence { continue }
            bestByGroup[info.group] = (detection, info)
        }

        self.detections = bestByGroup.values.map(\.detection)
        let instructions = bestByGroup.values
            .sorted { $0.detection.confidence > $1.detection.confidence }
            .map { CareInstruction(category: $0.info.category, status: $0.info.status,
                                   headline: $0.info.headline, detail: $0.info.detail) }
        sections = CareSection.sections(from: instructions)
        tips = Self.tips(for: bestByGroup.mapValues(\.detection.label))
    }

    private static func tips(for labels: [String: String]) -> [String] {
        var tips: [String] = []
        let wash = labels["wash"] ?? ""
        if wash == "hand_wash" || wash.hasSuffix("very_delicate") || wash == "machine_wash_delicate" {
            tips.append(L("Perte zvlášť nebo v pracím sáčku a použijte jemný prací prostředek.",
                          "Wash separately or in a laundry bag and use a mild detergent."))
        }
        if wash == "DN_wash", let cleaning = labels["dryclean"], cleaning != "DN_dry_clean" {
            tips.append(L("Tenhle kus svěřte čistírně.", "Take this item to a professional cleaner."))
        }
        if labels["tumble"] == "DN_tumble_dry", labels["natural"] == nil {
            tips.append(L("Sušte na vzduchu: na šňůře, u pletenin raději vleže.",
                          "Air dry: on a line, or flat for knitwear."))
        }
        if labels.count < 3 {
            tips.append(L("Našel jsem jen málo symbolů. Zkuste štítek vyfotit zblízka, rovně a při dobrém světle.",
                          "Only a few symbols were found. Try a close, straight photo in good light."))
        }
        return tips
    }
}
