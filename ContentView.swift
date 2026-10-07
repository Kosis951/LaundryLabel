import PhotosUI
import SwiftUI

enum ScanKind {
    case label, garment
}

struct ContentView: View {
    @State private var kind: ScanKind = .label
    @State private var image: UIImage?
    @State private var showResult = false
    @State private var showCamera = false
    @State private var showLibrary = false
    @State private var photoItem: PhotosPickerItem?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    Text(L("Zjisti, jak se o oblečení starat.", "Find out how to care for your clothes."))
                        .font(.title3)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    ScanCard(
                        icon: "tag.fill",
                        title: L("Vyfotit štítek", "Scan a care label"),
                        text: L("Aplikace přečte symboly na štítku a vysvětlí, co se smí a co ne.",
                                "The app reads the symbols on the label and explains what is allowed."),
                        onCamera: { start(.label, camera: true) },
                        onLibrary: { start(.label, camera: false) }
                    )

                    ScanCard(
                        icon: "tshirt.fill",
                        title: L("Vyfotit oděv", "Scan a garment"),
                        text: L("Nemáš štítek? Aplikace odhadne druh oděvu, ty vybereš materiál a dostaneš doporučení.",
                                "No label? The app guesses the garment type, you pick the material and get advice."),
                        onCamera: { start(.garment, camera: true) },
                        onLibrary: { start(.garment, camera: false) }
                    )
                }
                .padding()
            }
            .navigationTitle("LaundryLabel")
            .navigationDestination(isPresented: $showResult) {
                if let image {
                    switch kind {
                    case .label: LabelResultView(image: image)
                    case .garment: GarmentResultView(image: image)
                    }
                }
            }
            .fullScreenCover(isPresented: $showCamera) {
                CameraPicker { picked in
                    image = picked
                    showResult = true
                }
                .ignoresSafeArea()
            }
            .photosPicker(isPresented: $showLibrary, selection: $photoItem, matching: .images)
            .onChange(of: photoItem) { _, item in
                guard let item else { return }
                Task {
                    if let data = try? await item.loadTransferable(type: Data.self), let picked = UIImage(data: data) {
                        image = picked
                        showResult = true
                    }
                    photoItem = nil
                }
            }
        }
    }

    private func start(_ kind: ScanKind, camera: Bool) {
        self.kind = kind
        if camera {
            showCamera = true
        } else {
            showLibrary = true
        }
    }
}

private struct ScanCard: View {
    let icon: String
    let title: String
    let text: String
    let onCamera: () -> Void
    let onLibrary: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(title, systemImage: icon)
                .font(.title2.bold())
            Text(text)
                .font(.subheadline)
                .foregroundStyle(.secondary)

            HStack(spacing: 12) {
                if CameraPicker.isAvailable {
                    Button(action: onCamera) {
                        Label(L("Fotoaparát", "Camera"), systemImage: "camera.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                }
                Button(action: onLibrary) {
                    Label(L("Galerie", "Library"), systemImage: "photo")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }
            .controlSize(.large)
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 16))
    }
}

#Preview {
    ContentView()
}
