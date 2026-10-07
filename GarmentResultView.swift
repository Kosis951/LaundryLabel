import SwiftUI

struct GarmentResultView: View {
    let image: UIImage

    @State private var isClassifying = true
    @State private var recognized = false
    @State private var type: GarmentType = .tshirt
    @State private var material: Material = .cotton

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .frame(maxWidth: .infinity, maxHeight: 260)

                if isClassifying {
                    ProgressView(L("Poznávám oděv…", "Recognising the garment…"))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 40)
                } else {
                    selection
                    CareSectionList(sections: CareSection.sections(from: GarmentCare.instructions(for: type, material: material)),
                                    emptyText: "–")
                    TipsView(tips: GarmentCare.tips(for: type, material: material))
                    Text(L("Jde o obecné doporučení pro daný materiál. Pokud má oděv štítek, řiď se jím.",
                           "This is general advice for the material. If the garment has a care label, follow it."))
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .padding()
        }
        .navigationTitle(L("Oděv", "Garment"))
        .navigationBarTitleDisplayMode(.inline)
        .task {
            let guess = await GarmentClassifier.classify(image)
            if let guessedType = guess.type {
                type = guessedType
                recognized = true
            }
            material = guess.material ?? type.commonMaterials[0]
            isClassifying = false
        }
    }

    private var selection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(recognized ? L("Vypadá to jako", "This looks like") : L("Druh jsem nepoznal, vyber ho", "Type not recognised, pick one"))
                    .foregroundStyle(.secondary)
                Spacer()
                Picker(L("Druh oděvu", "Garment type"), selection: $type) {
                    ForEach(GarmentType.allCases) { Text($0.name).tag($0) }
                }
            }
            .onChange(of: type) { _, newType in
                if !newType.commonMaterials.contains(material) {
                    material = newType.commonMaterials[0]
                }
            }

            Text(L("Z čeho je? Materiál z fotky spolehlivě poznat nejde.", "What is it made of? Material can't be told reliably from a photo."))
                .font(.subheadline)
                .foregroundStyle(.secondary)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(materialChoices) { choice in
                        Button(choice.name) { material = choice }
                            .buttonStyle(.bordered)
                            .tint(choice == material ? .accentColor : .secondary)
                    }
                }
            }
        }
    }

    /// Nejdřív obvyklé materiály pro daný druh, pak ostatní.
    private var materialChoices: [Material] {
        type.commonMaterials + Material.allCases.filter { !type.commonMaterials.contains($0) }
    }
}
