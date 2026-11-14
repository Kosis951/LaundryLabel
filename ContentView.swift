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
    @State private var showAbout = false
    @State private var showWardrobe = false
    @State private var showWashTogether = false
    @ObservedObject private var wardrobe = WardrobeStore.shared

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    header

                    VStack(spacing: 18) {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 320), spacing: 18, alignment: .top)], spacing: 18) {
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

                        WardrobeCard(
                            count: wardrobe.items.count,
                            onOpen: { showWardrobe = true },
                            onWashTogether: { showWashTogether = true }
                        )
                        legend
                    }
                    .padding(.horizontal)
                    .padding(.bottom)
                    .readableWidth(1060)
                }
            }
            .background(Color(.systemGroupedBackground))
            .ignoresSafeArea(edges: .top)
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(isPresented: $showResult) {
                if let image {
                    switch kind {
                    case .label: LabelResultView(image: image)
                    case .garment: GarmentResultView(image: image)
                    }
                }
            }
            .fullScreenCover(isPresented: $showCamera) {
                CameraPicker(kind: kind) { picked in
                    image = picked
                    showResult = true
                }
                .ignoresSafeArea()
            }
            .navigationDestination(isPresented: $showWardrobe) { WardrobeView() }
            .navigationDestination(isPresented: $showWashTogether) { WardrobeView(startSelecting: true) }
            .sheet(isPresented: $showAbout) { AboutView() }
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

    private var header: some View {
        VStack(spacing: 10) {
            Image("Logo")
                .resizable()
                .frame(width: 96, height: 96)
                .clipShape(RoundedRectangle(cornerRadius: 22))
                .overlay(RoundedRectangle(cornerRadius: 22).strokeBorder(.white.opacity(0.6), lineWidth: 2))
                .shadow(color: .black.opacity(0.25), radius: 12, y: 6)
            Text("LaundryLabel")
                .font(.system(.largeTitle, design: .rounded, weight: .heavy))
            Text(L("Zjisti, jak se o oblečení starat.", "Find out how to care for your clothes."))
                .font(.system(.subheadline, design: .rounded, weight: .medium))
                .opacity(0.9)
        }
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity)
        .padding(.top, 76)
        .padding(.bottom, 58)
        .background(LinearGradient.brand, in: WaveEdge())
        .overlay(alignment: .topTrailing) {
            Button {
                showAbout = true
            } label: {
                Image(systemName: "info.circle")
                    .font(.title2)
                    .foregroundStyle(.white)
                    .padding(12)
            }
            .accessibilityLabel(L("O aplikaci", "About"))
            .padding(.top, 52)
            .padding(.trailing, 8)
        }
    }

    /// Vysvětlivka barev, které se používají u pokynů.
    private var legend: some View {
        HStack(spacing: 14) {
            ForEach([(CareStatus.allowed, L("lze", "OK")),
                     (.caution, L("opatrně", "careful")),
                     (.forbidden, L("nesmí se", "don't"))], id: \.1) { status, text in
                Label(text, systemImage: status.icon)
                    .labelStyle(.titleAndIcon)
                    .foregroundStyle(status.color)
            }
        }
        .font(.system(.footnote, design: .rounded, weight: .semibold))
        .padding(.top, 4)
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

/// Karta šatníku na úvodní obrazovce.
private struct WardrobeCard: View {
    let count: Int
    let onOpen: () -> Void
    let onWashTogether: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 14) {
                Image(systemName: "hanger")
                    .font(.title2)
                    .foregroundStyle(.white)
                    .frame(width: 52, height: 52)
                    .background(LinearGradient.brand, in: Circle())
                VStack(alignment: .leading, spacing: 2) {
                    Text(L("Můj šatník", "My wardrobe"))
                        .font(.system(.title2, design: .rounded, weight: .bold))
                    Text(count == 0 ? L("Zatím prázdný", "Empty so far") : L("Uložené kusy: \(count)", "Saved items: \(count)"))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            Text(L("Ukládej si svoje kusy a nech si spočítat, co můžeš prát spolu: barvy, teplotu i sušičku.",
                   "Save your pieces and let the app work out what can go in one load: colours, temperature and dryer."))
                .font(.subheadline)
                .foregroundStyle(.secondary)
            HStack(spacing: 12) {
                Button(action: onWashTogether) {
                    Label(L("Co prát spolu", "Wash together"), systemImage: "washer.fill")
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .disabled(count == 0)
                Button(action: onOpen) {
                    Label(L("Šatník", "Wardrobe"), systemImage: "square.grid.2x2")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
            }
            .buttonBorderShape(.capsule)
            .controlSize(.large)
        }
        .stitchedCard()
    }
}

private struct ScanCard: View {
    let icon: String
    let title: String
    let text: String
    let onCamera: () -> Void
    let onLibrary: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 14) {
                Image(systemName: icon)
                    .font(.title2)
                    .foregroundStyle(.white)
                    .frame(width: 52, height: 52)
                    .background(LinearGradient.brand, in: Circle())
                Text(title)
                    .font(.system(.title2, design: .rounded, weight: .bold))
            }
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
            .buttonBorderShape(.capsule)
            .controlSize(.large)
        }
        .stitchedCard()
    }
}

#Preview {
    ContentView()
}
