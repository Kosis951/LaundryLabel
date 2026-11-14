import SwiftUI
import UIKit

extension GarmentType: Codable {}
extension Material: Codable {}

/// Barva kusu pro třídění prádla.
enum ColorGroup: String, Codable, CaseIterable, Identifiable {
    case white, light, colored, dark

    var id: Self { self }

    var name: String {
        switch self {
        case .white: L("Bílé", "White")
        case .light: L("Světlé", "Light")
        case .colored: L("Barevné", "Coloured")
        case .dark: L("Tmavé", "Dark")
        }
    }

    var swatch: Color {
        switch self {
        case .white: Color(white: 0.97)
        case .light: Color(red: 0.93, green: 0.86, blue: 0.74)
        case .colored: Color(red: 0.93, green: 0.35, blue: 0.40)
        case .dark: Color(red: 0.16, green: 0.18, blue: 0.26)
        }
    }

    /// Které barvy se perou spolu: bílé zvlášť, světlé s barevnými, tmavé zvlášť.
    var load: Int {
        switch self {
        case .white: 0
        case .light, .colored: 1
        case .dark: 2
        }
    }
}

/// Jeden kus oblečení uložený v šatníku.
struct WardrobeItem: Codable, Identifiable, Equatable {
    var id = UUID()
    var name: String
    var color: ColorGroup
    var type: GarmentType?
    var material: Material?
    /// Symboly přečtené ze štítku. Prázdné = pokyny podle druhu a materiálu.
    var symbols: [String] = []
    var added = Date()

    var profile: CareProfile {
        let byMaterial = type.flatMap { type in material.map { CareProfile.from(type: type, material: $0) } }
        return symbols.isEmpty ? (byMaterial ?? CareProfile()) : CareProfile.from(symbols: symbols, fallback: byMaterial)
    }

    var fromLabel: Bool { !symbols.isEmpty }

    /// Pokyny k zobrazení: ze štítku, nebo obecné podle materiálu.
    var instructions: [CareInstruction] {
        if fromLabel {
            return symbols.compactMap { SymbolCatalog.info(for: $0) }.map {
                CareInstruction(category: $0.category, status: $0.status, headline: $0.headline, detail: $0.detail)
            }
        }
        guard let type, let material else { return [] }
        return GarmentCare.instructions(for: type, material: material)
    }
}

/// Šatník uložený jen v telefonu: seznam kusů v JSONu a k nim zmenšené fotky.
final class WardrobeStore: ObservableObject {
    static let shared = WardrobeStore()

    @Published private(set) var items: [WardrobeItem] = []

    private let folder: URL = {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let folder = base.appendingPathComponent("wardrobe", isDirectory: true)
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder
    }()
    private var listURL: URL { folder.appendingPathComponent("items.json") }
    private let thumbnails = NSCache<NSUUID, UIImage>()

    private init() {
        if let data = try? Data(contentsOf: listURL),
           let saved = try? JSONDecoder().decode([WardrobeItem].self, from: data) {
            items = saved
        }
    }

    @MainActor
    func add(_ item: WardrobeItem, photo: UIImage?) {
        if let photo, let data = photo.normalized(maxSide: 800).jpegData(compressionQuality: 0.8) {
            try? data.write(to: photoURL(item.id), options: .atomic)
        }
        items.insert(item, at: 0)
        save()
    }

    @MainActor
    func update(_ item: WardrobeItem) {
        guard let index = items.firstIndex(where: { $0.id == item.id }) else { return }
        items[index] = item
        save()
    }

    @MainActor
    func remove(_ ids: Set<UUID>) {
        for id in ids {
            try? FileManager.default.removeItem(at: photoURL(id))
            thumbnails.removeObject(forKey: id as NSUUID)
        }
        items.removeAll { ids.contains($0.id) }
        save()
    }

    @MainActor
    func removeAll() { remove(Set(items.map(\.id))) }

    func photo(for id: UUID) -> UIImage? {
        if let cached = thumbnails.object(forKey: id as NSUUID) { return cached }
        guard let image = UIImage(contentsOfFile: photoURL(id).path) else { return nil }
        thumbnails.setObject(image, forKey: id as NSUUID)
        return image
    }

    private func photoURL(_ id: UUID) -> URL { folder.appendingPathComponent("\(id.uuidString).jpg") }

    private func save() {
        try? JSONEncoder().encode(items).write(to: listURL, options: .atomic)
    }
}

/// Jedna pračka: co do ní patří a na jaký program.
struct WashLoad: Identifiable {
    let id = UUID()
    let colors: [ColorGroup]
    let items: [WardrobeItem]
    let temperature: Int?
    let cycle: WashCycle
    let noBleach: Bool
    /// Kusy, které z pračky nesmí do sušičky.
    let notForDryer: [WardrobeItem]
    /// Nejšetrnější úroveň sušičky pro zbytek, nebo `nil`, když to nevíme.
    let dryer: TumbleLevel?
    let notes: [String]
}

/// Výsledek třídění: pračky, ruční praní a kusy, které do vody nepatří.
struct WashPlan {
    let loads: [WashLoad]
    let handWash: [WardrobeItem]
    let noWash: [WardrobeItem]

    init(_ items: [WardrobeItem]) {
        noWash = items.filter { !$0.profile.washable }
        handWash = items.filter { $0.profile.washable && $0.profile.cycle == .hand }
        let machine = items.filter { $0.profile.washable && $0.profile.cycle != .hand }

        // Nejdřív podle barev, pak uvnitř jedné barvy oddělit kusy, kterým by společný program ublížil.
        var loads: [WashLoad] = []
        for group in Dictionary(grouping: machine, by: \.color.load).sorted(by: { $0.key < $1.key }) {
            let delicate = group.value.filter { $0.profile.cycle >= .delicate }
            let sturdy = group.value.filter { $0.profile.cycle < .delicate }
            // Jemné kusy spolu s odolnými jen tehdy, když je jich v pračce většina; jinak by se kvůli
            // jednomu svetru pralo všechno na vlnu.
            if !delicate.isEmpty, !sturdy.isEmpty, delicate.count < sturdy.count {
                loads.append(Self.load(sturdy))
                loads.append(Self.load(delicate))
            } else {
                loads.append(Self.load(group.value))
            }
        }
        self.loads = loads
    }

    private static func load(_ items: [WardrobeItem]) -> WashLoad {
        let profiles = items.map(\.profile)
        let known = profiles.compactMap(\.maxTemperature)
        let temperature = known.min()
        let cycle = profiles.map(\.cycle).max() ?? .normal
        let colors = ColorGroup.allCases.filter { color in items.contains { $0.color == color } }

        var notes: [String] = []
        if known.count < profiles.count {
            notes.append(L("U některých kusů neznám teplotu, proto počítám s tou nejnižší známou.",
                           "Some items have no known temperature, so the lowest known one is used."))
        }
        if let temperature, let hottest = known.max(), hottest - temperature >= 20,
           let limiting = items.first(where: { $0.profile.maxTemperature == temperature }) {
            notes.append(L("„\(limiting.name)“ snese jen \(temperature) °C, ostatní by šly až na \(hottest) °C. Pokud chceš prát tepleji, dej ho zvlášť.",
                           "“\(limiting.name)” only takes \(temperature) °C while the rest could go up to \(hottest) °C. Wash it separately for a hotter cycle."))
        }
        if colors.contains(.light), colors.contains(.colored) {
            notes.append(L("Světlé s barevnými jen na nižší teplotu, nové barevné kusy raději zvlášť.",
                           "Light with coloured items only at lower heat; wash new coloured pieces separately."))
        }

        let notForDryer = items.filter { $0.profile.tumble == .no }
        let rest = items.filter { $0.profile.tumble != .no }
        let dryer: TumbleLevel? = rest.isEmpty || rest.contains { $0.profile.tumble == nil }
            ? nil : rest.compactMap(\.profile.tumble).max()

        return WashLoad(colors: colors, items: items, temperature: temperature, cycle: cycle,
                        noBleach: profiles.contains { $0.noBleach }, notForDryer: notForDryer, dryer: dryer, notes: notes)
    }
}
