import CoreML
import UIKit
import Vision

struct Detection: Identifiable {
    let id = UUID()
    let label: String
    let confidence: Float
    /// Normalizovaný rámeček (0–1) s počátkem vlevo nahoře.
    let box: CGRect
}

enum DetectorError: LocalizedError {
    case modelMissing
    case badImage

    var errorDescription: String? {
        switch self {
        case .modelMissing: L("V aplikaci chybí model pro rozpoznávání symbolů.", "The symbol recognition model is missing from the app.")
        case .badImage: L("Fotku se nepodařilo zpracovat.", "The photo could not be processed.")
        }
    }
}

/// Najde na fotce štítku symboly údržby pomocí vlastního modelu (Create ML, běží jen v telefonu).
enum SymbolDetector {
    static let minimumConfidence: Float = 0.3

    private static let model: VNCoreMLModel? = {
        guard let url = Bundle.main.url(forResource: "CareSymbolDetector", withExtension: "mlmodelc"),
              let model = try? MLModel(contentsOf: url)
        else { return nil }
        return try? VNCoreMLModel(for: model)
    }()

    static func detect(in image: UIImage) async throws -> [Detection] {
        guard let model else { throw DetectorError.modelMissing }
        guard let cgImage = image.normalized(maxSide: 1600).cgImage else { throw DetectorError.badImage }

        return try await Task.detached(priority: .userInitiated) {
            let request = VNCoreMLRequest(model: model)
            // Trénovací fotky byly roztažené na čtverec, stejně tedy připravíme i vstup.
            request.imageCropAndScaleOption = .scaleFill
            try VNImageRequestHandler(cgImage: cgImage).perform([request])
            let observations = request.results as? [VNRecognizedObjectObservation] ?? []
            return observations.compactMap { observation -> Detection? in
                guard let best = observation.labels.first, best.confidence >= minimumConfidence else { return nil }
                let box = observation.boundingBox
                return Detection(
                    label: best.identifier,
                    confidence: best.confidence,
                    box: CGRect(x: box.minX, y: 1 - box.maxY, width: box.width, height: box.height)
                )
            }
        }.value
    }
}

extension UIImage {
    /// Zmenší fotku a srovná orientaci, aby Vision dostal obrázek „hlavou nahoru“.
    func normalized(maxSide: CGFloat) -> UIImage {
        let longest = max(size.width, size.height)
        guard longest > 0 else { return self }
        let scale = min(1, maxSide / longest)
        let target = CGSize(width: size.width * scale, height: size.height * scale)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        return UIGraphicsImageRenderer(size: target, format: format).image { _ in
            draw(in: CGRect(origin: .zero, size: target))
        }
    }
}
