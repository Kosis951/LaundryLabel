import CoreML
import UIKit
import Vision

struct GarmentGuess {
    var type: GarmentType?
    var material: Material?
    /// Oděv jsme poznali podle toho, co si uživatel dříve uložil.
    var fromWardrobe = false
}

/// Odhadne druh oděvu z fotky: vlastní model (Create ML) + vestavěný klasifikátor iOS pro upřesnění.
enum GarmentClassifier {
    private static let model: VNCoreMLModel? = {
        guard let url = Bundle.main.url(forResource: "GarmentTypeClassifier", withExtension: "mlmodelc"),
              let model = try? MLModel(contentsOf: url)
        else { return nil }
        return try? VNCoreMLModel(for: model)
    }()

    /// Třídy vlastního modelu. Čepice a boty model zná, ale aplikace se jimi nezabývá.
    private static let ownClasses: [String: GarmentType] = [
        "t-shirt": .tshirt, "shirt": .shirt, "longsleeve": .sweater, "outwear": .jacket,
        "pants": .trousers, "shorts": .shorts, "dress": .dress, "skirt": .skirt,
        "hoodie": .hoodie, "blazer": .suit, "polo": .tshirt, "undershirt": .underwear,
    ]

    /// Třídy vestavěného klasifikátoru, které umí odhad upřesnit.
    private static let builtInClasses: [String: GarmentGuess] = [
        "jeans": GarmentGuess(type: .jeans, material: .denim),
        "hoodie": GarmentGuess(type: .hoodie, material: .cotton),
        "suit": GarmentGuess(type: .suit),
        "tuxedo": GarmentGuess(type: .suit),
        "sock": GarmentGuess(type: .socks),
        "swimsuit": GarmentGuess(type: .sportswear, material: .elastaneBlend),
        "wetsuit": GarmentGuess(type: .sportswear, material: .elastaneBlend),
    ]

    /// Upřesnění dává smysl jen u podobného druhu (džíny místo kalhot, mikina místo svetru…).
    private static func compatible(_ refined: GarmentType, with own: GarmentType?) -> Bool {
        switch refined {
        case .jeans: [.trousers, .shorts].contains(own)
        case .hoodie: [.sweater, .jacket, .tshirt].contains(own)
        case .suit: [.jacket, .shirt].contains(own)
        default: own == nil
        }
    }

    static func classify(_ image: UIImage) async -> (guess: GarmentGuess, image: CGImage?) {
        guard let cgImage = image.normalized(maxSide: 1024).cgImage else { return (GarmentGuess(), nil) }
        let guess = await Task.detached(priority: .userInitiated) { () -> GarmentGuess in
            if let saved = LearnedStore.shared.match(kind: .garment, image: cgImage) {
                let parts = saved.split(separator: "|").map(String.init)
                if parts.count == 2, let type = GarmentType(rawValue: parts[0]), let material = Material(rawValue: parts[1]) {
                    return GarmentGuess(type: type, material: material, fromWardrobe: true)
                }
            }

            // Vlastní model rozhoduje o druhu. Požadavky běží každý zvlášť: když jeden selže
            // (vestavěný klasifikátor třeba v simulátoru), nesmí shodit ten druhý.
            var guess = GarmentGuess()
            var ownConfidence: Float = 0
            if let model {
                let request = VNCoreMLRequest(model: model)
                request.imageCropAndScaleOption = .scaleFill
                try? VNImageRequestHandler(cgImage: cgImage).perform([request])
                if let best = (request.results as? [VNClassificationObservation])?.first, best.confidence >= 0.5 {
                    guess.type = ownClasses[best.identifier]
                    ownConfidence = best.confidence
                }
            }

            // Vestavěný klasifikátor iOS jen upřesňuje (džíny, mikina, oblek…).
            let builtIn = VNClassifyImageRequest()
            try? VNImageRequestHandler(cgImage: cgImage).perform([builtIn])
            let refinement = (builtIn.results ?? [])
                .filter { $0.confidence > 0.3 }
                .sorted { $0.confidence > $1.confidence }
                .compactMap { builtInClasses[$0.identifier] }
                .first { refined in
                    guard let refinedType = refined.type else { return false }
                    return compatible(refinedType, with: guess.type) || ownConfidence < 0.5
                }
            return refinement ?? guess
        }.value
        return (guess, cgImage)
    }
}
