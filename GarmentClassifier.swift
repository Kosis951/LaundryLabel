import UIKit
import Vision

struct GarmentGuess {
    var type: GarmentType?
    var material: Material?
}

/// Odhadne druh oděvu z fotky vestavěným klasifikátorem iOS (Vision).
enum GarmentClassifier {
    private static let mapping: [String: GarmentGuess] = [
        "jeans": GarmentGuess(type: .jeans, material: .denim),
        "hoodie": GarmentGuess(type: .hoodie, material: .cotton),
        "jacket": GarmentGuess(type: .jacket),
        "lab_coat": GarmentGuess(type: .coat, material: .cotton),
        "suit": GarmentGuess(type: .suit),
        "tuxedo": GarmentGuess(type: .suit),
        "gown": GarmentGuess(type: .dress),
        "wedding_dress": GarmentGuess(type: .dress),
        "kimono": GarmentGuess(type: .dress),
        "sari": GarmentGuess(type: .dress),
        "sock": GarmentGuess(type: .socks),
        "swimsuit": GarmentGuess(type: .sportswear, material: .elastaneBlend),
        "wetsuit": GarmentGuess(type: .sportswear, material: .elastaneBlend),
    ]

    static func classify(_ image: UIImage) async -> GarmentGuess {
        guard let cgImage = image.normalized(maxSide: 1024).cgImage else { return GarmentGuess() }
        return await Task.detached(priority: .userInitiated) {
            let request = VNClassifyImageRequest()
            try? VNImageRequestHandler(cgImage: cgImage).perform([request])
            let best = (request.results ?? [])
                .filter { $0.confidence > 0.15 }
                .sorted { $0.confidence > $1.confidence }
                .first { mapping[$0.identifier] != nil }
            return best.flatMap { mapping[$0.identifier] } ?? GarmentGuess()
        }.value
    }
}
