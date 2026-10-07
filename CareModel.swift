import SwiftUI

enum CareCategory: CaseIterable, Identifiable {
    case washing, tumbleDrying, naturalDrying, ironing, bleaching, professionalCleaning

    var id: Self { self }

    var title: String {
        switch self {
        case .washing: L("Praní", "Washing")
        case .tumbleDrying: L("Sušička", "Tumble drying")
        case .naturalDrying: L("Sušení na vzduchu", "Air drying")
        case .ironing: L("Žehlení", "Ironing")
        case .bleaching: L("Bělení", "Bleaching")
        case .professionalCleaning: L("Čistírna", "Professional cleaning")
        }
    }

    var icon: String {
        switch self {
        case .washing: "washer"
        case .tumbleDrying: "dryer"
        case .naturalDrying: "sun.max"
        case .ironing: "thermometer.medium"
        case .bleaching: "drop.triangle"
        case .professionalCleaning: "sparkles"
        }
    }
}

enum CareStatus {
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

    /// Čím vyšší, tím přísnější. Kategorie se obarví podle nejpřísnějšího pokynu.
    var severity: Int {
        switch self {
        case .unknown: 0
        case .allowed: 1
        case .caution: 2
        case .forbidden: 3
        }
    }
}

struct CareInstruction: Identifiable {
    let id = UUID()
    let category: CareCategory
    let status: CareStatus
    let headline: Loc
    let detail: Loc
}

/// Jedna kategorie údržby a pokyny, které k ní máme. Bez pokynů = nevíme.
struct CareSection: Identifiable {
    let category: CareCategory
    let instructions: [CareInstruction]

    var id: CareCategory { category }

    var status: CareStatus {
        instructions.map(\.status).max { $0.severity < $1.severity } ?? .unknown
    }

    static func sections(from instructions: [CareInstruction]) -> [CareSection] {
        CareCategory.allCases.map { category in
            CareSection(category: category, instructions: instructions.filter { $0.category == category })
        }
    }
}
