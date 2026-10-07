import SwiftUI

/// Výsledek rozboru štítku tak, jak ho vrací Claude (viz schéma v LabelAnalyzer).
struct CareResult: Decodable {
    let labelFound: Bool
    let summary: String
    let material: String
    let washing: CareItem
    let bleaching: CareItem
    let tumbleDrying: CareItem
    let naturalDrying: CareItem
    let ironing: CareItem
    let professionalCleaning: CareItem
    let tips: [String]

    enum CodingKeys: String, CodingKey {
        case labelFound = "label_found"
        case summary, material, washing, bleaching
        case tumbleDrying = "tumble_drying"
        case naturalDrying = "natural_drying"
        case ironing
        case professionalCleaning = "professional_cleaning"
        case tips
    }

    var sections: [CareSection] {
        [
            CareSection(title: "Praní", icon: "washer", item: washing),
            CareSection(title: "Sušička", icon: "dryer", item: tumbleDrying),
            CareSection(title: "Sušení na vzduchu", icon: "sun.max", item: naturalDrying),
            CareSection(title: "Žehlení", icon: "thermometer.medium", item: ironing),
            CareSection(title: "Bělení", icon: "drop.triangle", item: bleaching),
            CareSection(title: "Čistírna", icon: "sparkles", item: professionalCleaning),
        ]
    }
}

struct CareItem: Decodable {
    let status: CareStatus
    let headline: String
    let detail: String
}

enum CareStatus: String, Decodable {
    case allowed, caution, forbidden, unknown

    var color: Color {
        switch self {
        case .allowed: .green
        case .caution: .orange
        case .forbidden: .red
        case .unknown: .gray
        }
    }

    var icon: String {
        switch self {
        case .allowed: "checkmark.circle.fill"
        case .caution: "exclamationmark.triangle.fill"
        case .forbidden: "xmark.circle.fill"
        case .unknown: "questionmark.circle"
        }
    }
}

struct CareSection: Identifiable {
    let title: String
    let icon: String
    let item: CareItem
    var id: String { title }
}
