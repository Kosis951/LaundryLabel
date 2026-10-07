import SwiftUI

struct LabelResultView: View {
    let image: UIImage

    private enum Phase {
        case loading
        case done(LabelAnalysis)
        case failed(String)
    }

    @State private var phase: Phase = .loading

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .overlay { boxes }
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .frame(maxHeight: 320)

                switch phase {
                case .loading:
                    ProgressView(L("Hledám symboly…", "Looking for symbols…"))
                        .padding(.vertical, 40)
                case .done(let analysis) where analysis.isEmpty:
                    ContentUnavailableView(
                        L("Žádné symboly jsem nenašel", "No symbols found"),
                        systemImage: "eye.slash",
                        description: Text(L("Zkus štítek vyfotit zblízka, rovně a při dobrém světle.",
                                            "Try a close, straight photo of the label in good light."))
                    )
                case .done(let analysis):
                    CareSectionList(sections: analysis.sections,
                                    emptyText: L("Na štítku jsem to nenašel", "Not found on the label"))
                    TipsView(tips: analysis.tips)
                    Text(L("Symboly rozpoznává model přímo v telefonu a může se splést. V rámečcích na fotce vidíš, co našel.",
                           "Symbols are recognised by an on-device model and may be wrong. The boxes on the photo show what it found."))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                case .failed(let message):
                    ContentUnavailableView(L("Nepovedlo se", "Something went wrong"),
                                           systemImage: "exclamationmark.triangle", description: Text(message))
                }
            }
            .padding()
        }
        .navigationTitle(L("Štítek", "Care label"))
        .navigationBarTitleDisplayMode(.inline)
        .task {
            do {
                phase = .done(LabelAnalysis(detections: try await SymbolDetector.detect(in: image)))
            } catch {
                phase = .failed(error.localizedDescription)
            }
        }
    }

    /// Rámečky kolem rozpoznaných symbolů.
    @ViewBuilder private var boxes: some View {
        if case .done(let analysis) = phase {
            GeometryReader { geometry in
                ForEach(analysis.detections) { detection in
                    let rect = CGRect(
                        x: detection.box.minX * geometry.size.width,
                        y: detection.box.minY * geometry.size.height,
                        width: detection.box.width * geometry.size.width,
                        height: detection.box.height * geometry.size.height
                    )
                    RoundedRectangle(cornerRadius: 4)
                        .stroke(Color.accentColor, lineWidth: 2)
                        .frame(width: rect.width, height: rect.height)
                        .position(x: rect.midX, y: rect.midY)
                }
            }
        }
    }
}
