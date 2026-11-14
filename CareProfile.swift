import Foundation

/// Program pračky od nejodolnějšího po nejšetrnější.
enum WashCycle: Int, Codable, Comparable {
    case normal, gentle, delicate, hand

    static func < (lhs: Self, rhs: Self) -> Bool { lhs.rawValue < rhs.rawValue }

    var name: String {
        switch self {
        case .normal: L("běžný program", "normal cycle")
        case .gentle: L("šetrný program", "gentle cycle")
        case .delicate: L("program na jemné prádlo / vlnu", "delicates / wool cycle")
        case .hand: L("ruční praní", "hand wash")
        }
    }

    /// Krátký název pro dlaždice v šatníku.
    var shortName: String {
        switch self {
        case .normal: L("běžný", "normal")
        case .gentle: L("šetrný", "gentle")
        case .delicate: L("jemné / vlna", "delicates")
        case .hand: L("ručně", "hand wash")
        }
    }
}

/// Co oděv snese v sušičce, od nejodolnějšího po zakázané.
enum TumbleLevel: Int, Codable, Comparable {
    case normal, low, no

    static func < (lhs: Self, rhs: Self) -> Bool { lhs.rawValue < rhs.rawValue }
}

/// Strojově čitelné shrnutí pokynů k praní. Z něj se počítá, co může do pračky spolu.
struct CareProfile: Codable, Equatable {
    /// `false` = do vody vůbec nepatří (čistírna, kůže, saka…).
    var washable = true
    /// Nejvyšší teplota praní ve °C. `nil` = štítek ji neuvádí.
    var maxTemperature: Int?
    var cycle: WashCycle = .normal
    /// `nil` = nevíme.
    var tumble: TumbleLevel?
    var noBleach = false

    var summary: String {
        guard washable else { return L("Neprat v pračce", "No machine wash") }
        let temperature = maxTemperature.map { "\($0) °C" } ?? L("? °C", "? °C")
        return "\(temperature) · \(cycle.shortName)"
    }

    /// Profil ze symbolů přečtených ze štítku. Co na štítku chybí, doplní `fallback` (např. podle materiálu).
    static func from(symbols: [String], fallback: CareProfile? = nil) -> CareProfile {
        var profile = fallback ?? CareProfile()
        let set = Set(symbols)
        if let washLabel = symbols.first(where: { SymbolCatalog.info(for: $0)?.group == "wash" }) {
            profile.washable = true
            profile.maxTemperature = Int(washLabel.prefix { $0.isNumber }) ?? (washLabel == "hand_wash" ? 30 : fallback?.maxTemperature)
            switch washLabel {
            case "DN_wash": profile.washable = false
            case "hand_wash": profile.cycle = .hand
            case "machine_wash_delicate": profile.cycle = .delicate
            case "machine_wash_permanent_press": profile.cycle = .gentle
            case _ where washLabel.hasSuffix("_very_delicate"): profile.cycle = .delicate
            case _ where washLabel.hasSuffix("_delicate"): profile.cycle = .gentle
            default: profile.cycle = .normal
            }
        }
        if set.contains("DN_tumble_dry") { profile.tumble = .no }
        else if set.contains("tumble_dry_low") { profile.tumble = .low }
        else if !set.isDisjoint(with: ["tumble_dry_normal", "tumble_dry_medium"]) { profile.tumble = .normal }
        if set.contains("DN_bleach") { profile.noBleach = true }
        return profile
    }

    /// Obecný profil podle druhu oděvu a materiálu (odpovídá pravidlům v `GarmentCare`).
    static func from(type: GarmentType, material: Material) -> CareProfile {
        var p: CareProfile = switch material {
        case .cotton: CareProfile(maxTemperature: 40, cycle: .normal, tumble: .low, noBleach: false)
        case .linen: CareProfile(maxTemperature: 40, cycle: .gentle, tumble: .no, noBleach: true)
        case .wool: CareProfile(maxTemperature: 30, cycle: .delicate, tumble: .no, noBleach: true)
        case .cashmere: CareProfile(maxTemperature: 20, cycle: .hand, tumble: .no, noBleach: true)
        case .silk: CareProfile(maxTemperature: 30, cycle: .hand, tumble: .no, noBleach: true)
        case .viscose: CareProfile(maxTemperature: 30, cycle: .gentle, tumble: .no, noBleach: true)
        case .polyester, .polyamide: CareProfile(maxTemperature: 40, cycle: .normal, tumble: .low, noBleach: true)
        case .acrylic: CareProfile(maxTemperature: 30, cycle: .gentle, tumble: .low, noBleach: true)
        case .elastaneBlend: CareProfile(maxTemperature: 30, cycle: .gentle, tumble: .no, noBleach: true)
        case .denim: CareProfile(maxTemperature: 40, cycle: .normal, tumble: .low, noBleach: true)
        case .leather: CareProfile(washable: false, tumble: .no, noBleach: true)
        case .down: CareProfile(maxTemperature: 30, cycle: .gentle, tumble: .low, noBleach: true)
        }
        switch type {
        case .suit, .coat:
            if material != .down && material != .leather {
                p.washable = false
                p.tumble = .no
            }
        case .sweater:
            if material == .cotton { p.tumble = .no }
        case .underwear, .socks:
            if material == .cotton { p.maxTemperature = 60 }
        default:
            break
        }
        return p
    }
}
