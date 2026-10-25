import CoreML
import UIKit
import Vision

struct Detection: Identifiable {
    let id = UUID()
    var label: String
    var confidence: Float
    /// Normalizovaný rámeček (0–1) s počátkem vlevo nahoře.
    let box: CGRect
    /// Výřez symbolu z fotky, pro náhled a pro učení z oprav.
    let crop: CGImage
    /// Odpověď pochází z opravy uživatele, ne z modelu.
    var learned = false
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

/// Čtení štítku ve dvou krocích, oba běží jen v telefonu:
///  1. detektor (Create ML) najde na fotce, kde symboly jsou,
///  2. klasifikátor (Create ML) každý výřez pojmenuje; naučené opravy uživatele mají přednost.
enum SymbolDetector {
    /// Detektor pouštíme s nízkým prahem, aby nic nepřehlédl; plané rámečky pak vyřadí klasifikátor.
    static let detectorThreshold = 0.08
    static let classifierThreshold: Float = 0.5
    private static let cropPadding: CGFloat = 0.15

    private static func loadModel(_ name: String) -> VNCoreMLModel? {
        guard let url = Bundle.main.url(forResource: name, withExtension: "mlmodelc"),
              let model = try? MLModel(contentsOf: url)
        else { return nil }
        return try? VNCoreMLModel(for: model)
    }

    private static let detector: VNCoreMLModel? = {
        let model = loadModel("CareSymbolDetector")
        // Detektor z Create ML má prahy jako volitelné vstupy; bez nich by zahodil vše pod 0,25.
        model?.featureProvider = try? MLDictionaryFeatureProvider(
            dictionary: ["confidenceThreshold": detectorThreshold, "iouThreshold": 0.4])
        return model
    }()
    private static let classifier = loadModel("CareSymbolClassifier")

    /// Fotka připravená pro rozpoznávání a symboly, které na ní model našel.
    struct Scan {
        let image: CGImage
        var detections: [Detection]
    }

    static func scan(_ image: UIImage) async throws -> Scan {
        guard let detector else { throw DetectorError.modelMissing }
        guard let cgImage = image.normalized(maxSide: 2000).cgImage else { throw DetectorError.badImage }

        return try await Task.detached(priority: .userInitiated) {
            // Kromě celé fotky projdeme i čtyři překrývající se části: symboly jsou v nich větší
            // a detektor jich najde víc (na testovacích fotkách zvedlo úplnost z 80 na 89 %).
            let full = CGRect(x: 0, y: 0, width: cgImage.width, height: cgImage.height)
            var regions = [full]
            for x in [0, 0.4] {
                for y in [0, 0.4] {
                    regions.append(CGRect(x: full.width * x, y: full.height * y,
                                          width: full.width * 0.6, height: full.height * 0.6).integral)
                }
            }

            var detections: [Detection] = []
            for region in regions {
                guard let part = cgImage.cropping(to: region) else { continue }
                let request = VNCoreMLRequest(model: detector)
                // Trénovací fotky byly roztažené na čtverec, stejně tedy připravíme i vstup.
                request.imageCropAndScaleOption = .scaleFill
                try VNImageRequestHandler(cgImage: part).perform([request])
                for observation in request.results as? [VNRecognizedObjectObservation] ?? [] {
                    guard let best = observation.labels.first else { continue }
                    let b = observation.boundingBox
                    let box = CGRect(
                        x: (region.minX + b.minX * region.width) / full.width,
                        y: (region.minY + (1 - b.maxY) * region.height) / full.height,
                        width: b.width * region.width / full.width,
                        height: b.height * region.height / full.height
                    )
                    if let detection = makeDetection(in: cgImage, box: box, fallback: (best.identifier, best.confidence)) {
                        detections.append(detection)
                    }
                }
            }
            return Scan(image: cgImage, detections: detections)
        }.value
    }

    /// Symbol, který uživatel označil ručně ťuknutím do fotky. `center` a `side` jsou v podílu šířky/výšky fotky.
    static func manualDetection(in image: CGImage, center: CGPoint, side: CGFloat) -> Detection? {
        let height = side * CGFloat(image.width) / CGFloat(image.height)
        let box = CGRect(x: center.x - side / 2, y: center.y - height / 2, width: side, height: height)
            .intersection(CGRect(x: 0, y: 0, width: 1, height: 1))
        return makeDetection(in: image, box: box, fallback: ("", 0), keepRejected: true)
    }

    /// Vyřízne symbol a pojmenuje ho: klasifikátor, případně odpověď detektoru; naučené opravy mají přednost.
    private static func makeDetection(in image: CGImage, box: CGRect, fallback: (label: String, confidence: Float),
                                      keepRejected: Bool = false) -> Detection? {
        guard let crop = crop(image, to: box) else { return nil }
        var detection = Detection(label: fallback.label, confidence: fallback.confidence, box: box, crop: crop)
        if let refined = classify(crop) {
            detection.label = refined.label
            detection.confidence = refined.confidence
            // Nejistý výsledek u automaticky nalezeného rámečku bereme jako planý poplach.
            if refined.confidence < classifierThreshold, !keepRejected { return nil }
        } else if fallback.confidence < 0.25, !keepRejected {
            return nil
        }
        if let learned = LearnedStore.shared.match(kind: .symbol, image: crop) {
            detection.label = learned
            detection.confidence = 1
            detection.learned = true
        }
        if detection.label == LearnedStore.notASymbol, !keepRejected { return nil }
        return detection
    }

    private static func crop(_ image: CGImage, to box: CGRect) -> CGImage? {
        let width = CGFloat(image.width), height = CGFloat(image.height)
        let rect = CGRect(x: box.minX * width, y: box.minY * height, width: box.width * width, height: box.height * height)
            .insetBy(dx: -box.width * width * cropPadding, dy: -box.height * height * cropPadding)
            .intersection(CGRect(x: 0, y: 0, width: width, height: height))
            .integral
        guard rect.width >= 8, rect.height >= 8 else { return nil }
        return image.cropping(to: rect)
    }

    private static func classify(_ crop: CGImage) -> (label: String, confidence: Float)? {
        guard let classifier else { return nil }
        let request = VNCoreMLRequest(model: classifier)
        request.imageCropAndScaleOption = .scaleFill
        try? VNImageRequestHandler(cgImage: crop).perform([request])
        guard let best = (request.results as? [VNClassificationObservation])?.first else { return nil }
        return (best.identifier, best.confidence)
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
