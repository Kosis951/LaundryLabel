import SwiftUI
import Vision

/// Příklad, který aplikaci naučil uživatel: otisk obrázku a správná odpověď k němu.
struct LearnedExample: Codable, Identifiable {
    enum Kind: String, Codable { case symbol, garment }

    let id: UUID
    let kind: Kind
    /// Symbol: název třídy nebo `LearnedStore.notASymbol`. Oděv: "druh|materiál".
    let label: String
    /// Archivovaný otisk obrázku (VNFeaturePrintObservation).
    let print: Data
}

/// Místní „paměť“ aplikace. Nic neopouští telefon.
///
/// Učení funguje jako hledání nejbližšího souseda: nový výřez se porovná s uloženými otisky
/// a když je některému dost podobný, použije se odpověď, kterou k němu dal uživatel.
final class LearnedStore: ObservableObject {
    static let shared = LearnedStore()
    static let notASymbol = "none"

    /// Největší vzdálenost otisků, při které ještě věříme, že jde o totéž.
    static let symbolThreshold: Float = 0.45
    static let garmentThreshold: Float = 0.55

    @Published private(set) var examples: [LearnedExample] = []
    private var prints: [UUID: VNFeaturePrintObservation] = [:]
    private let lock = NSLock()

    private let fileURL: URL = {
        let folder = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder.appendingPathComponent("learned.json")
    }()

    private init() {
        if let data = try? Data(contentsOf: fileURL),
           let saved = try? JSONDecoder().decode([LearnedExample].self, from: data) {
            examples = saved
            for example in saved {
                prints[example.id] = try? NSKeyedUnarchiver.unarchivedObject(ofClass: VNFeaturePrintObservation.self, from: example.print)
            }
        }
    }

    func count(of kind: LearnedExample.Kind) -> Int {
        examples.filter { $0.kind == kind }.count
    }

    @MainActor
    func add(kind: LearnedExample.Kind, label: String, image: CGImage) {
        guard let observation = Self.featurePrint(of: image),
              let data = try? NSKeyedArchiver.archivedData(withRootObject: observation, requiringSecureCoding: true)
        else { return }
        let example = LearnedExample(id: UUID(), kind: kind, label: label, print: data)
        lock.withLock { prints[example.id] = observation }
        examples.append(example)
        save()
    }

    @MainActor
    func reset() {
        lock.withLock { prints.removeAll() }
        examples.removeAll()
        save()
    }

    /// Nejpodobnější naučený příklad, pokud je dost blízko.
    func match(kind: LearnedExample.Kind, image: CGImage) -> String? {
        let candidates = lock.withLock { examples.filter { $0.kind == kind }.compactMap { example in
            prints[example.id].map { (example.label, $0) }
        } }
        guard !candidates.isEmpty, let query = Self.featurePrint(of: image) else { return nil }
        var best: (label: String, distance: Float)?
        for (label, observation) in candidates {
            var distance: Float = 0
            guard (try? query.computeDistance(&distance, to: observation)) != nil else { continue }
            if distance < (best?.distance ?? .infinity) { best = (label, distance) }
        }
        let threshold = kind == .symbol ? Self.symbolThreshold : Self.garmentThreshold
        guard let best, best.distance <= threshold else { return nil }
        return best.label
    }

    private func save() {
        try? JSONEncoder().encode(examples).write(to: fileURL, options: .atomic)
    }

    private static func featurePrint(of image: CGImage) -> VNFeaturePrintObservation? {
        let request = VNGenerateImageFeaturePrintRequest()
        try? VNImageRequestHandler(cgImage: image).perform([request])
        return request.results?.first
    }
}
