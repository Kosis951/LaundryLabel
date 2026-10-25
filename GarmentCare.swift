import Foundation

enum GarmentType: String, CaseIterable, Identifiable {
    case tshirt, shirt, sweater, hoodie, jeans, trousers, shorts, dress, skirt
    case jacket, coat, suit, underwear, socks, sportswear

    var id: Self { self }

    var name: String {
        switch self {
        case .tshirt: L("Tričko", "T-shirt")
        case .shirt: L("Košile / halenka", "Shirt / blouse")
        case .sweater: L("Svetr", "Sweater")
        case .hoodie: L("Mikina", "Hoodie")
        case .jeans: L("Džíny", "Jeans")
        case .trousers: L("Kalhoty", "Trousers")
        case .shorts: L("Kraťasy", "Shorts")
        case .dress: L("Šaty", "Dress")
        case .skirt: L("Sukně", "Skirt")
        case .jacket: L("Bunda", "Jacket")
        case .coat: L("Kabát", "Coat")
        case .suit: L("Sako / oblek", "Blazer / suit")
        case .underwear: L("Spodní prádlo", "Underwear")
        case .socks: L("Ponožky", "Socks")
        case .sportswear: L("Sportovní oblečení", "Sportswear")
        }
    }

    /// Materiály, ze kterých se daný druh nejčastěji šije. První je výchozí volba.
    var commonMaterials: [Material] {
        switch self {
        case .tshirt: [.cotton, .elastaneBlend, .polyester, .viscose, .linen]
        case .shirt: [.cotton, .linen, .viscose, .polyester, .silk]
        case .sweater: [.cotton, .wool, .acrylic, .cashmere, .viscose]
        case .hoodie: [.cotton, .polyester, .elastaneBlend]
        case .jeans: [.denim, .elastaneBlend]
        case .trousers: [.cotton, .polyester, .wool, .linen, .elastaneBlend, .viscose]
        case .shorts: [.cotton, .denim, .polyester, .linen]
        case .dress: [.viscose, .cotton, .polyester, .silk, .linen, .wool]
        case .skirt: [.polyester, .cotton, .viscose, .denim, .wool, .leather]
        case .jacket: [.polyester, .polyamide, .down, .denim, .leather, .cotton]
        case .coat: [.wool, .cashmere, .polyester, .down]
        case .suit: [.wool, .polyester, .linen, .cotton]
        case .underwear: [.cotton, .elastaneBlend, .polyamide, .silk]
        case .socks: [.cotton, .wool, .polyamide]
        case .sportswear: [.polyester, .elastaneBlend, .polyamide]
        }
    }
}

enum Material: String, CaseIterable, Identifiable {
    case cotton, linen, wool, cashmere, silk, viscose, polyester, polyamide, acrylic
    case elastaneBlend, denim, leather, down

    var id: Self { self }

    var name: String {
        switch self {
        case .cotton: L("Bavlna", "Cotton")
        case .linen: L("Len", "Linen")
        case .wool: L("Vlna", "Wool")
        case .cashmere: L("Kašmír", "Cashmere")
        case .silk: L("Hedvábí", "Silk")
        case .viscose: L("Viskóza", "Viscose")
        case .polyester: L("Polyester", "Polyester")
        case .polyamide: L("Polyamid / nylon", "Polyamide / nylon")
        case .acrylic: L("Akryl", "Acrylic")
        case .elastaneBlend: L("Směs s elastanem", "Elastane blend")
        case .denim: L("Denim", "Denim")
        case .leather: L("Kůže", "Leather")
        case .down: L("Peří", "Down")
        }
    }
}

/// Obecná doporučení pro kombinaci druh oděvu × materiál. Štítek má vždy přednost.
enum GarmentCare {
    private typealias Rule = (status: CareStatus, cs: String, en: String, detailCs: String, detailEn: String)

    static func instructions(for type: GarmentType, material: Material) -> [CareInstruction] {
        var rules = base(for: material)
        adjust(&rules, for: type, material: material)
        return CareCategory.allCases.compactMap { category in
            guard let rule = rules[category] else { return nil }
            return CareInstruction(category: category, status: rule.status,
                                   headline: Loc(cs: rule.cs, en: rule.en),
                                   detail: Loc(cs: rule.detailCs, en: rule.detailEn))
        }
    }

    static func tips(for type: GarmentType, material: Material) -> [String] {
        var tips: [String] = []
        switch type {
        case .jeans:
            tips.append(L("Perte naruby a jen když je to potřeba, déle vydrží barva.",
                          "Wash inside out and only when needed to keep the colour."))
        case .sweater:
            tips.append(L("Po vyprání svetr vytvarujte a sušte vleže, na ramínku se vytáhne.",
                          "Reshape after washing and dry flat; a hanger will stretch it."))
        case .sportswear:
            tips.append(L("Nepoužívejte aviváž, ucpává funkční vlákna a oděv pak hůř odvádí pot.",
                          "Skip fabric softener; it clogs technical fibres and reduces wicking."))
        case .suit, .coat:
            tips.append(L("Mezi čištěními stačí vyvětrat a okartáčovat.",
                          "Between cleanings, airing and brushing is usually enough."))
        case .shirt:
            tips.append(L("Žehlí se nejlépe mírně vlhká.", "Easiest to iron while slightly damp."))
        case .underwear where material == .cotton:
            tips.append(L("Bílé bavlněné prádlo snese i 60 °C.", "White cotton underwear can take 60 °C."))
        default:
            break
        }
        return tips + materialTips(for: material)
    }

    static func materialTips(for material: Material) -> [String] {
        var tips: [String] = []
        switch material {
        case .wool, .cashmere:
            tips.append(L("Použijte prací prostředek na vlnu a nenechávejte dlouho namočené.",
                          "Use a wool detergent and do not soak for long."))
        case .down:
            tips.append(L("Do sušičky přidejte tenisové míčky, peří se rozbije a neslehne.",
                          "Add tennis balls to the dryer to break up clumps of down."))
        case .leather:
            tips.append(L("Skvrny otřete vlhkým hadříkem a kůži občas ošetřete balzámem.",
                          "Wipe stains with a damp cloth and condition the leather occasionally."))
        case .elastaneBlend:
            tips.append(L("Teplo ničí pružnost, perte i sušte při nízké teplotě.",
                          "Heat ruins the stretch; wash and dry at low temperatures."))
        case .viscose:
            tips.append(L("Mokrá viskóza je křehká, neždímejte ji.", "Wet viscose is fragile; do not wring it."))
        default:
            break
        }
        return tips
    }

    private static func base(for material: Material) -> [CareCategory: Rule] {
        let noBleach: Rule = (.forbidden, "Nebělit", "Do not bleach",
                              "Bělidlo by poškodilo vlákna nebo barvu.", "Bleach would damage the fibres or colour.")
        let cleaningOK: Rule = (.allowed, "Čistírna možná", "Dry cleaning possible",
                                "Chemické čištění materiálu nevadí.", "The material tolerates dry cleaning.")
        let noTumble: Rule = (.forbidden, "Nesušit v sušičce", "Do not tumble dry",
                              "Teplo a pohyb by materiál srazily nebo poškodily.",
                              "Heat and tumbling would shrink or damage the material.")
        let lowTumble: Rule = (.caution, "Sušička jen na nízkou teplotu", "Tumble dry low only",
                               "Šetrný program, vyndejte ještě mírně vlhké.",
                               "Gentle setting; take out while still slightly damp.")
        let lineDry: Rule = (.allowed, "Sušit na šňůře", "Line dry",
                             "Pověste na šňůru nebo ramínko.", "Hang on a line or hanger.")
        let flatDry: Rule = (.caution, "Sušit vleže", "Dry flat",
                             "Rozložte na ručník, mimo topení a slunce.", "Lay on a towel away from heat and sun.")
        let lowIron: Rule = (.caution, "Žehlit na nízkou teplotu", "Iron on low",
                             "Max. 110 °C, raději přes plátno.", "Max 110 °C, preferably through a cloth.")

        switch material {
        case .cotton:
            return [
                .washing: (.allowed, "Praní na 40 °C", "Wash at 40 °C",
                           "Barevné na 30–40 °C, bílé snese i 60 °C.", "Colours at 30–40 °C; whites can take 60 °C."),
                .bleaching: (.caution, "Jen kyslíkové bělidlo", "Oxygen bleach only",
                             "U bílé bavlny lze, barevnou nebělte.", "Fine for white cotton; never for colours."),
                .tumbleDrying: lowTumble,
                .naturalDrying: lineDry,
                .ironing: (.allowed, "Žehlit až na 200 °C", "Iron at up to 200 °C",
                           "Bavlna snese vysokou teplotu i páru.", "Cotton takes high heat and steam."),
                .professionalCleaning: cleaningOK,
            ]
        case .linen:
            return [
                .washing: (.allowed, "Praní na 40 °C", "Wash at 40 °C",
                           "Šetrný program, nepřeplňujte buben.", "Gentle cycle; do not overload the drum."),
                .bleaching: noBleach,
                .tumbleDrying: (.caution, "Sušičku raději ne", "Better not tumble dry",
                                "Len se v sušičce sráží a silně mačká.", "Linen shrinks and creases badly in a dryer."),
                .naturalDrying: lineDry,
                .ironing: (.allowed, "Žehlit až na 200 °C", "Iron at up to 200 °C",
                           "Nejlépe ještě vlhký a s párou.", "Best while still damp, with steam."),
                .professionalCleaning: cleaningOK,
            ]
        case .wool:
            return [
                .washing: (.caution, "Ručně nebo program na vlnu, 30 °C", "Hand wash or wool cycle, 30 °C",
                           "Vyšší teplota a tření vlnu zplstí.", "Higher heat and friction will felt the wool."),
                .bleaching: noBleach, .tumbleDrying: noTumble, .naturalDrying: flatDry,
                .ironing: (.caution, "Žehlit přes vlhké plátno", "Iron through a damp cloth",
                           "Max. 150 °C, nikdy přímo na vlnu.", "Max 150 °C, never directly on the wool."),
                .professionalCleaning: cleaningOK,
            ]
        case .cashmere:
            return [
                .washing: (.caution, "Jen ručně ve studené vodě", "Hand wash in cold water only",
                           "Jemný prostředek, nemačkat a nekroutit.", "Mild detergent; do not squeeze or twist."),
                .bleaching: noBleach, .tumbleDrying: noTumble, .naturalDrying: flatDry, .ironing: lowIron,
                .professionalCleaning: (.allowed, "Čistírna doporučena", "Dry cleaning recommended",
                                        "Nejbezpečnější volba pro drahé kusy.", "The safest option for valuable pieces."),
            ]
        case .silk:
            return [
                .washing: (.caution, "Ručně do 30 °C", "Hand wash up to 30 °C",
                           "Prostředek na hedvábí, krátce a bez tření.", "Silk detergent, briefly and without rubbing."),
                .bleaching: noBleach, .tumbleDrying: noTumble,
                .naturalDrying: (.caution, "Sušit ve stínu", "Dry in shade",
                                 "Slunce hedvábí oslabuje a bělí.", "Sunlight weakens and fades silk."),
                .ironing: (.caution, "Žehlit na nízkou teplotu po rubu", "Iron on low, inside out",
                           "Bez páry, kapky vody dělají skvrny.", "No steam; water drops leave marks."),
                .professionalCleaning: cleaningOK,
            ]
        case .viscose:
            return [
                .washing: (.caution, "30 °C, šetrný program", "30 °C, gentle cycle",
                           "Viskóza se snadno sráží a za mokra trhá.", "Viscose shrinks easily and tears when wet."),
                .bleaching: noBleach, .tumbleDrying: noTumble,
                .naturalDrying: (.caution, "Sušit pověšené, bez ždímání", "Hang to dry without wringing",
                                 "Za mokra vytvarujte do původní velikosti.", "Reshape to the original size while wet."),
                .ironing: (.caution, "Žehlit po rubu, max. 150 °C", "Iron inside out, max 150 °C",
                           "Po líci se leskne.", "Ironing the face leaves shiny marks."),
                .professionalCleaning: cleaningOK,
            ]
        case .polyester, .polyamide:
            return [
                .washing: (.allowed, "Praní na 30–40 °C", "Wash at 30–40 °C",
                           "Syntetika se pere snadno a rychle schne.", "Synthetics wash easily and dry fast."),
                .bleaching: noBleach, .tumbleDrying: lowTumble, .naturalDrying: lineDry, .ironing: lowIron,
                .professionalCleaning: cleaningOK,
            ]
        case .acrylic:
            return [
                .washing: (.caution, "30 °C, šetrný program", "30 °C, gentle cycle",
                           "Perte naruby, akryl snadno žmolkuje.", "Wash inside out; acrylic pills easily."),
                .bleaching: noBleach, .tumbleDrying: lowTumble, .naturalDrying: flatDry,
                .ironing: (.caution, "Žehlit jen výjimečně, bez páry", "Iron rarely, without steam",
                           "Max. 110 °C, teplem se trvale deformuje.", "Max 110 °C; heat deforms it permanently."),
                .professionalCleaning: cleaningOK,
            ]
        case .elastaneBlend:
            return [
                .washing: (.caution, "30–40 °C, šetrný program", "30–40 °C, gentle cycle",
                           "Vyšší teplota ničí pružná vlákna.", "Higher heat destroys the elastic fibres."),
                .bleaching: noBleach, .tumbleDrying: noTumble, .naturalDrying: lineDry, .ironing: lowIron,
                .professionalCleaning: (.caution, "Čistírnu raději ne", "Better avoid dry cleaning",
                                        "Rozpouštědla mohou elastan poškodit.", "Solvents can damage elastane."),
            ]
        case .denim:
            return [
                .washing: (.allowed, "Praní na 30–40 °C naruby", "Wash at 30–40 °C inside out",
                           "S podobnými barvami, tmavý denim pouští.", "With similar colours; dark denim bleeds."),
                .bleaching: noBleach, .tumbleDrying: lowTumble, .naturalDrying: lineDry,
                .ironing: (.allowed, "Žehlit až na 150–200 °C", "Iron at 150–200 °C",
                           "Denim s elastanem jen na střední teplotu.", "Stretch denim on medium heat only."),
                .professionalCleaning: cleaningOK,
            ]
        case .leather:
            return [
                .washing: (.forbidden, "Neprat", "Do not wash",
                           "Voda kůži ztvrdne a zdeformuje.", "Water stiffens and deforms leather."),
                .bleaching: noBleach, .tumbleDrying: noTumble,
                .naturalDrying: (.caution, "Nechat volně uschnout", "Let it air dry",
                                 "Na ramínku, daleko od topení a slunce.", "On a hanger, away from heat and sun."),
                .ironing: (.forbidden, "Nežehlit", "Do not iron",
                           "Teplo kůži poškodí.", "Heat damages leather."),
                .professionalCleaning: (.caution, "Jen specializovaná čistírna kůže", "Leather specialist only",
                                        "Běžné chemické čištění kůži vysuší.", "Regular dry cleaning dries leather out."),
            ]
        case .down:
            return [
                .washing: (.caution, "30 °C, šetrný program", "30 °C, gentle cycle",
                           "Prostředek na peří, bez aviváže, důkladně vymáchat.", "Down detergent, no softener, rinse well."),
                .bleaching: noBleach,
                .tumbleDrying: (.allowed, "Sušička na nízkou teplotu", "Tumble dry on low",
                                "Sušička je pro peří nejlepší, sušte až do úplného proschnutí.",
                                "A dryer is best for down; dry until completely dry."),
                .naturalDrying: (.caution, "Na vzduchu jen v nouzi", "Air dry only if you must",
                                 "Schne dlouho a peří se sléhá, průběžně protřepávejte.",
                                 "It dries slowly and clumps; shake it out regularly."),
                .ironing: (.forbidden, "Nežehlit", "Do not iron",
                           "Vrchní látka se může roztavit.", "The shell fabric can melt."),
                .professionalCleaning: (.caution, "Jen čistírna se zkušeností s peřím", "Down-experienced cleaner only",
                                        "Rozpouštědla peří odmastí.", "Solvents strip the natural oils from down."),
            ]
        }
    }

    private static func adjust(_ rules: inout [CareCategory: Rule], for type: GarmentType, material: Material) {
        switch type {
        case .suit, .coat:
            guard material != .down, material != .leather else { return }
            // Saka a kabáty mají výztuhy a podšívku, které praní nevydrží.
            rules[.washing] = (.forbidden, "Neprat v pračce", "Do not machine wash",
                               "Výztuhy a podšívka by se zdeformovaly.", "The structure and lining would deform.")
            rules[.tumbleDrying] = (.forbidden, "Nesušit v sušičce", "Do not tumble dry",
                                    "Oděv by ztratil tvar.", "The garment would lose its shape.")
            rules[.naturalDrying] = (.allowed, "Větrat na ramínku", "Air on a hanger",
                                     "Použijte široké ramínko, které drží tvar ramen.",
                                     "Use a wide hanger that supports the shoulders.")
            rules[.professionalCleaning] = (.allowed, "Čistírna doporučena", "Dry cleaning recommended",
                                            "Pro saka a kabáty nejbezpečnější volba.",
                                            "The safest option for blazers and coats.")
        case .sweater:
            rules[.naturalDrying] = (.caution, "Sušit vleže", "Dry flat",
                                     "Pletenina se na šňůře vytáhne.", "Knitwear stretches on a line.")
            if material == .cotton {
                rules[.tumbleDrying] = (.caution, "Sušičku raději ne", "Better not tumble dry",
                                        "Bavlněný úplet se v sušičce sráží.", "Cotton knits shrink in a dryer.")
            }
        case .underwear, .socks:
            guard material == .cotton else { return }
            rules[.washing] = (.allowed, "Praní na 40–60 °C", "Wash at 40–60 °C",
                               "Vyšší teplota je hygieničtější, barevné perte na 40 °C.",
                               "Higher heat is more hygienic; wash colours at 40 °C.")
        default:
            break
        }
    }
}
