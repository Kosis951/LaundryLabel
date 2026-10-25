import Foundation

/// Význam jednotlivých tříd, které umí detektor rozpoznat (GINETEX / ISO 3758 a americké ASTM varianty).
struct SymbolInfo {
    /// Symboly ve stejné skupině se na štítku vylučují, bere se ten nejjistější.
    let group: String
    let category: CareCategory
    let status: CareStatus
    let headline: Loc
    let detail: Loc
}

enum SymbolCatalog {
    static func info(for label: String) -> SymbolInfo? { table[label] }

    /// Všechny symboly dané kategorie, pro ruční opravu.
    static func labels(in category: CareCategory) -> [String] {
        table.filter { $0.value.category == category }.keys.sorted {
            (table[$0]?.headline.text ?? "") < (table[$1]?.headline.text ?? "")
        }
    }

    private static func wash(_ temperature: Int, bars: Int) -> SymbolInfo {
        let program: Loc = switch bars {
        case 0: Loc(cs: "běžný program", en: "normal cycle")
        case 1: Loc(cs: "šetrný program", en: "gentle cycle")
        default: Loc(cs: "velmi šetrný program", en: "very gentle cycle")
        }
        let detail: Loc = switch bars {
        case 0: Loc(cs: "Perte nejvýše na \(temperature) °C, běžné odstřeďování.",
                    en: "Wash at up to \(temperature) °C with normal spinning.")
        case 1: Loc(cs: "Perte nejvýše na \(temperature) °C, s menší náplní a šetrnějším odstřeďováním.",
                    en: "Wash at up to \(temperature) °C with a reduced load and gentler spin.")
        default: Loc(cs: "Perte nejvýše na \(temperature) °C na program pro jemné prádlo nebo vlnu, s minimálním odstřeďováním.",
                     en: "Wash at up to \(temperature) °C on a delicates or wool cycle with minimal spinning.")
        }
        return SymbolInfo(
            group: "wash", category: .washing, status: bars == 0 ? .allowed : .caution,
            headline: Loc(cs: "Max. \(temperature) °C, \(program.cs)", en: "Max \(temperature) °C, \(program.en)"),
            detail: detail
        )
    }

    private static func item(
        _ group: String, _ category: CareCategory, _ status: CareStatus,
        _ headlineCs: String, _ headlineEn: String, _ detailCs: String, _ detailEn: String
    ) -> SymbolInfo {
        SymbolInfo(group: group, category: category, status: status,
                   headline: Loc(cs: headlineCs, en: headlineEn), detail: Loc(cs: detailCs, en: detailEn))
    }

    private static let table: [String: SymbolInfo] = [
        // Praní
        "30C": wash(30, bars: 0), "30C_delicate": wash(30, bars: 1), "30C_very_delicate": wash(30, bars: 2),
        "40C": wash(40, bars: 0), "40C_delicate": wash(40, bars: 1), "40C_very_delicate": wash(40, bars: 2),
        "50C": wash(50, bars: 0), "60C": wash(60, bars: 0), "70C": wash(70, bars: 0), "95C": wash(95, bars: 0),
        "machine_wash_normal": item("wash", .washing, .allowed,
            "Praní v pračce, běžný program", "Machine wash, normal cycle",
            "Štítek neuvádí teplotu. Když si nejste jistí, perte na 30–40 °C.",
            "The label gives no temperature. If unsure, wash at 30–40 °C."),
        "machine_wash_permanent_press": item("wash", .washing, .caution,
            "Praní v pračce, šetrný program", "Machine wash, gentle cycle",
            "Program pro nemačkavé prádlo: menší náplň a šetrnější odstřeďování.",
            "Permanent press cycle: reduced load and gentler spin."),
        "machine_wash_delicate": item("wash", .washing, .caution,
            "Praní v pračce, velmi šetrný program", "Machine wash, delicate cycle",
            "Program pro jemné prádlo s minimálním odstřeďováním.",
            "Delicates cycle with minimal spinning."),
        "hand_wash": item("wash", .washing, .caution,
            "Jen ruční praní", "Hand wash only",
            "Perte v ruce ve vlažné vodě do 40 °C, nedrhněte a neždímejte.",
            "Wash by hand in lukewarm water up to 40 °C; do not rub or wring."),
        "DN_wash": item("wash", .washing, .forbidden,
            "Neprat", "Do not wash",
            "Výrobek se nesmí prát ve vodě. Obvykle patří do čistírny.",
            "Do not wash in water. The item usually needs professional cleaning."),

        // Bělení
        "bleach": item("bleach", .bleaching, .allowed,
            "Bělení povoleno", "Bleaching allowed",
            "Lze použít jakékoli bělidlo, i chlorové.", "Any bleach may be used, including chlorine."),
        "chlorine_bleach": item("bleach", .bleaching, .allowed,
            "Lze bělit chlorem", "Chlorine bleach allowed",
            "Lze použít chlorové bělidlo.", "Chlorine bleach may be used."),
        "non_chlorine_bleach": item("bleach", .bleaching, .caution,
            "Jen bělidla bez chloru", "Non-chlorine bleach only",
            "Používejte pouze kyslíková bělidla, chlor by látku poškodil.",
            "Use oxygen-based bleach only; chlorine would damage the fabric."),
        "DN_bleach": item("bleach", .bleaching, .forbidden,
            "Nebělit", "Do not bleach",
            "Nepoužívejte žádné bělidlo ani prací prostředky s bělicí složkou.",
            "Do not use any bleach or detergents with bleaching agents."),

        // Sušička
        "tumble_dry_normal": item("tumble", .tumbleDrying, .allowed,
            "Lze sušit v sušičce", "Tumble drying allowed",
            "Lze sušit v bubnové sušičce bez omezení teploty.", "Can be tumble dried at any heat setting."),
        "tumble_dry_medium": item("tumble", .tumbleDrying, .allowed,
            "Sušička, normální teplota", "Tumble dry, normal heat",
            "Lze sušit v sušičce při běžné teplotě (do 80 °C).", "Can be tumble dried at normal heat (up to 80 °C)."),
        "tumble_dry_low": item("tumble", .tumbleDrying, .caution,
            "Sušička jen na nízkou teplotu", "Tumble dry, low heat only",
            "Sušte v sušičce na šetrný program (do 60 °C).", "Tumble dry on a gentle setting (up to 60 °C)."),
        "DN_tumble_dry": item("tumble", .tumbleDrying, .forbidden,
            "Nesušit v sušičce", "Do not tumble dry",
            "Sušička by oděv mohla srazit nebo poškodit.", "A tumble dryer could shrink or damage the item."),

        // Sušení na vzduchu
        "line_dry": item("natural", .naturalDrying, .allowed,
            "Sušit na šňůře", "Line dry",
            "Po odstředění pověste na šňůru nebo ramínko.", "After spinning, hang on a line or hanger."),
        "line_dry_in_shade": item("natural", .naturalDrying, .caution,
            "Sušit na šňůře ve stínu", "Line dry in shade",
            "Pověste mimo přímé slunce, jinak mohou vyblednout barvy.",
            "Hang away from direct sunlight to prevent fading."),
        "drip_dry": item("natural", .naturalDrying, .caution,
            "Sušit odkapáním", "Drip dry",
            "Pověste mokré, bez odstřeďování a ždímání.", "Hang up soaking wet, without spinning or wringing."),
        "dry_flat": item("natural", .naturalDrying, .caution,
            "Sušit vleže", "Dry flat",
            "Rozložte na rovnou plochu, pověšený oděv by se vytáhl.",
            "Lay flat to dry; hanging would stretch the item."),
        "DN_dry": item("natural", .naturalDrying, .forbidden,
            "Nesušit", "Do not dry",
            "Štítek zakazuje běžné sušení, řiďte se slovním pokynem výrobce.",
            "The label prohibits regular drying; follow the maker's written instructions."),
        "shade_dry": item("shade", .naturalDrying, .caution,
            "Sušit ve stínu", "Dry in shade",
            "Nesušte na přímém slunci.", "Do not dry in direct sunlight."),
        "wring": item("wring", .naturalDrying, .allowed,
            "Lze ždímat", "Wringing allowed",
            "Oděv lze ručně vyždímat.", "The item may be wrung by hand."),
        "DN_wring": item("wring", .naturalDrying, .forbidden,
            "Neždímat", "Do not wring",
            "Vodu jen jemně vymáčkněte, nekruťte.", "Gently press the water out; do not twist."),

        // Žehlení
        "iron": item("iron", .ironing, .allowed,
            "Žehlení povoleno", "Ironing allowed",
            "Lze žehlit při jakékoli teplotě.", "Can be ironed at any temperature."),
        "iron_low": item("iron", .ironing, .caution,
            "Žehlit max. na 110 °C", "Iron at max 110 °C",
            "Jedna tečka: nízká teplota, raději bez páry.", "One dot: low heat, preferably without steam."),
        "iron_medium": item("iron", .ironing, .allowed,
            "Žehlit max. na 150 °C", "Iron at max 150 °C",
            "Dvě tečky: střední teplota.", "Two dots: medium heat."),
        "iron_high": item("iron", .ironing, .allowed,
            "Žehlit max. na 200 °C", "Iron at max 200 °C",
            "Tři tečky: vysoká teplota.", "Three dots: high heat."),
        "DN_iron": item("iron", .ironing, .forbidden,
            "Nežehlit", "Do not iron",
            "Žehlička by látku mohla roztavit nebo poškodit.", "An iron could melt or damage the fabric."),
        "DN_steam": item("steam", .ironing, .caution,
            "Žehlit bez páry", "Do not steam",
            "Nepoužívejte napařování.", "Do not use steam."),

        // Čistírna
        "dry_clean": item("dryclean", .professionalCleaning, .allowed,
            "Chemické čištění povoleno", "Dry cleaning allowed",
            "Oděv lze dát do čistírny.", "The item can be dry cleaned."),
        "dry_clean_any_solvent": item("dryclean", .professionalCleaning, .allowed,
            "Chemické čištění (A)", "Dry clean (A)",
            "Čistírna může použít jakékoli rozpouštědlo.", "The cleaner may use any solvent."),
        "dry_clean_any_solvent_except_trichloroethylene": item("dryclean", .professionalCleaning, .allowed,
            "Chemické čištění (P)", "Dry clean (P)",
            "Běžné chemické čištění perchlorethylenem nebo uhlovodíky.",
            "Standard dry cleaning with perchloroethylene or hydrocarbons."),
        "dry_clean_any_solvent_except_trichloroethylene_delicate": item("dryclean", .professionalCleaning, .caution,
            "Šetrné chemické čištění (P)", "Gentle dry clean (P)",
            "Chemické čištění šetrným postupem, upozorněte na to čistírnu.",
            "Dry clean with a gentle process; tell your cleaner."),
        "dry_clean_petrol_only": item("dryclean", .professionalCleaning, .caution,
            "Chemické čištění (F)", "Dry clean (F)",
            "Jen uhlovodíková rozpouštědla, ne perchlorethylen.",
            "Hydrocarbon solvents only, no perchloroethylene."),
        "DN_dry_clean": item("dryclean", .professionalCleaning, .forbidden,
            "Nečistit chemicky", "Do not dry clean",
            "Oděv nepatří do chemické čistírny.", "The item must not be dry cleaned."),
        "wet_clean": item("wetclean", .professionalCleaning, .allowed,
            "Profesionální mokré čištění (W)", "Professional wet cleaning (W)",
            "Čistírna může oděv čistit ve vodě speciálním postupem.",
            "The cleaner may clean the item in water using a professional process."),
    ]
}
