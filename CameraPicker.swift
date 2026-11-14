import SwiftUI
import UIKit

/// Systémový fotoaparát zabalený pro SwiftUI, s vodicím rámečkem a radou, jak fotit.
struct CameraPicker: UIViewControllerRepresentable {
    var kind: ScanKind = .label
    let onImage: (UIImage) -> Void
    @Environment(\.dismiss) private var dismiss

    static var isAvailable: Bool {
        UIImagePickerController.isSourceTypeAvailable(.camera)
    }

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.delegate = context.coordinator
        // Vodicí rámeček je spočítaný pro náhled na iPhonu; na iPadu má fotoaparát jiné rozložení.
        if UIDevice.current.userInterfaceIdiom == .phone {
            picker.cameraOverlayView = Self.guideOverlay(for: kind)
        }
        return picker
    }

    /// Rámeček a rada přes náhled fotoaparátu. Nereaguje na dotyk, ovládání fotoaparátu zůstává.
    private static func guideOverlay(for kind: ScanKind) -> UIView {
        let bounds = UIScreen.main.bounds
        let overlay = UIView(frame: bounds)
        overlay.isUserInteractionEnabled = false
        overlay.backgroundColor = .clear

        // Náhled fotoaparátu má poměr 4 : 3 a začíná pod horní lištou.
        let previewTop: CGFloat = 100
        let previewHeight = bounds.width * 4 / 3
        let size = kind == .label
            ? CGSize(width: bounds.width * 0.8, height: previewHeight * 0.42)
            : CGSize(width: bounds.width * 0.86, height: previewHeight * 0.72)
        let frame = CGRect(x: (bounds.width - size.width) / 2, y: previewTop + (previewHeight - size.height) / 2,
                           width: size.width, height: size.height)

        let border = CAShapeLayer()
        border.path = UIBezierPath(roundedRect: frame, cornerRadius: 18).cgPath
        border.strokeColor = UIColor.white.cgColor
        border.fillColor = UIColor.clear.cgColor
        border.lineWidth = 3
        border.lineDashPattern = [14, 10]
        border.shadowColor = UIColor.black.cgColor
        border.shadowOpacity = 0.5
        border.shadowRadius = 4
        overlay.layer.addSublayer(border)

        let hint = UILabel()
        hint.text = kind == .label
            ? L("Štítek do rámečku: zblízka, rovně a ve světle", "Fit the label in the frame: close, straight, well lit")
            : L("Celý kus do rámečku, nejlépe rozložený", "Fit the whole garment in the frame, laid flat")
        hint.font = .systemFont(ofSize: 15, weight: .semibold)
        hint.textColor = .white
        hint.textAlignment = .center
        hint.numberOfLines = 2
        hint.backgroundColor = UIColor.black.withAlphaComponent(0.45)
        hint.layer.cornerRadius = 12
        hint.clipsToBounds = true
        hint.frame = CGRect(x: frame.minX, y: frame.minY - 54, width: frame.width, height: 44)
        overlay.addSubview(hint)
        return overlay
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        private let parent: CameraPicker

        init(_ parent: CameraPicker) {
            self.parent = parent
        }

        func imagePickerController(
            _ picker: UIImagePickerController,
            didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
        ) {
            if let image = info[.originalImage] as? UIImage {
                parent.onImage(image)
            }
            parent.dismiss()
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.dismiss()
        }
    }
}
