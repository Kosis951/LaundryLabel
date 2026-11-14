import SwiftUI

struct GarmentResultView: View {
    let image: UIImage

    @State private var isClassifying = true
    @State private var recognized = false
    @State private var type: GarmentType = .tshirt
    @State private var material: Material = .cotton
    @State private var fromWardrobe = false
    @State private var saved = false
    @State private var analyzed: CGImage?
    @State private var saving: WardrobeItem?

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
                    wardrobeButton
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
            .readableWidth()
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(L("Oděv", "Garment"))
        .navigationBarTitleDisplayMode(.inline)
        .task {
            guard isClassifying else { return }
            let (guess, cgImage) = await GarmentClassifier.classify(image)
            analyzed = cgImage
            fromWardrobe = guess.fromWardrobe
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
                Text(fromWardrobe ? L("Znám z tvého šatníku", "From your wardrobe")
                     : recognized ? L("Vypadá to jako", "This looks like")
                     : L("Druh jsem nepoznal, vyber ho", "Type not recognised, pick one"))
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

    /// Uloží kus do šatníku a zároveň do místní paměti, aby ho aplikace příště poznala i s materiálem.
    private var wardrobeButton: some View {
        Button {
            saving = WardrobeItem(name: type.name, color: .colored, type: type, material: material)
        } label: {
            Label(saved ? L("Uloženo v šatníku, příště ho poznám", "Saved to wardrobe, I'll recognise it next time")
                        : L("Uložit do šatníku", "Save to wardrobe"),
                  systemImage: saved ? "checkmark.circle.fill" : "hanger")
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)
        .buttonBorderShape(.capsule)
        .disabled(saved)
        .onChange(of: type) { saved = false }
        .onChange(of: material) { saved = false }
        .sheet(item: $saving) { draft in
            SaveToWardrobeSheet(draft: draft, photo: image) {
                if let analyzed {
                    LearnedStore.shared.add(kind: .garment, label: "\(type.rawValue)|\(material.rawValue)", image: analyzed)
                }
                saved = true
            }
        }
    }

    /// Nejdřív obvyklé materiály pro daný druh, pak ostatní.
    private var materialChoices: [Material] {
        type.commonMaterials + Material.allCases.filter { !type.commonMaterials.contains($0) }
    }
}
