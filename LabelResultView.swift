import SwiftUI

struct LabelResultView: View {
    let image: UIImage

    @State private var detections: [Detection]?
    @State private var labelText: LabelText = .empty
    @State private var scanned: CGImage?
    /// Symbol právě označený ťuknutím do fotky; přidá se, až uživatel vybere, co to je.
    @State private var pendingManual: Detection?
    @State private var errorMessage: String?
    @State private var correcting: Detection?
    @State private var saving: WardrobeItem?
    @State private var savedToWardrobe = false

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .overlay { boxes }
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .frame(maxHeight: 360)

                if detections != nil, errorMessage == nil {
                    Label(L("Chybí symbol? Ťukni na něj ve fotce a označ ho.", "Missing a symbol? Tap it in the photo to mark it."),
                          systemImage: "hand.tap")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                if let errorMessage {
                    ContentUnavailableView(L("Nepovedlo se", "Something went wrong"),
                                           systemImage: "exclamationmark.triangle", description: Text(errorMessage))
                } else if let detections {
                    let analysis = LabelAnalysis(detections: detections, text: labelText)
                    if analysis.isEmpty {
                        ContentUnavailableView(
                            L("Žádné symboly jsem nenašel", "No symbols found"),
                            systemImage: "eye.slash",
                            description: Text(L("Zkus štítek vyfotit zblízka, rovně a při dobrém světle, nebo symboly označ ťuknutím do fotky.",
                                                "Try a close, straight photo in good light, or mark the symbols by tapping the photo."))
                        )
                    } else {
                        if !analysis.detections.isEmpty {
                            symbolStrip(analysis.detections)
                        }
                        if !labelText.composition.isEmpty {
                            Label {
                                Text(L("Složení: ", "Composition: ") + labelText.compositionText)
                            } icon: {
                                Image(systemName: "tshirt")
                            }
                            .font(.subheadline.weight(.semibold))
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12))
                        }
                        CareSectionList(sections: analysis.sections,
                                        emptyText: L("Na štítku jsem to nenašel", "Not found on the label"))
                        TipsView(tips: analysis.tips)
                        saveButton(analysis)
                        Text(L("Symboly rozpoznává model přímo v telefonu a může se splést. Ťukni na symbol nahoře a oprav ho, aplikace si to zapamatuje.",
                               "Symbols are recognised by an on-device model and may be wrong. Tap a symbol above to correct it; the app will remember."))
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                } else {
                    ProgressView(L("Hledám symboly…", "Looking for symbols…"))
                        .padding(.vertical, 40)
                }
            }
            .padding()
            .readableWidth()
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(L("Štítek", "Care label"))
        .sheet(item: $saving) { draft in
            SaveToWardrobeSheet(draft: draft, photo: image) { savedToWardrobe = true }
        }
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $correcting) { detection in
            CorrectionSheet(detection: detection) { label in
                correct(detection, to: label)
            }
        }
        .sheet(item: $pendingManual) { detection in
            CorrectionSheet(detection: detection) { label in
                addManual(detection, as: label)
            }
        }
        .task {
            guard detections == nil else { return }
            do {
                let scan = try await SymbolDetector.scan(image)
                // Text (složení, slovní pokyny) přečte vestavěné rozpoznávání textu iOS.
                labelText = await LabelText.read(scan.image)
                scanned = scan.image
                detections = scan.detections
            } catch {
                errorMessage = error.localizedDescription
            }
        }
    }

    /// Uloží přečtené pokyny do šatníku, aby se kus dal později přidat do pračky s ostatními.
    private func saveButton(_ analysis: LabelAnalysis) -> some View {
        Button {
            var symbols = analysis.detections.map(\.label)
            for label in labelText.careLabels where !symbols.contains(label) {
                symbols.append(label)
            }
            let material = labelText.mainMaterial
            saving = WardrobeItem(
                name: material.map { L("Kus se štítkem (\($0.name.lowercased()))", "Labelled piece (\($0.name.lowercased()))") } ?? L("Kus se štítkem", "Labelled piece"),
                color: .colored, type: nil, material: material, symbols: symbols)
        } label: {
            Label(savedToWardrobe ? L("Uloženo v šatníku", "Saved to wardrobe") : L("Uložit do šatníku", "Save to wardrobe"),
                  systemImage: savedToWardrobe ? "checkmark.circle.fill" : "hanger")
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)
        .buttonBorderShape(.capsule)
        .controlSize(.large)
        .disabled(savedToWardrobe || analysis.detections.isEmpty && labelText.careLabels.isEmpty)
    }

    /// Nalezené symboly jako náhledy, na které jde ťuknout a opravit je.
    private func symbolStrip(_ found: [Detection]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(L("Rozpoznané symboly (ťuknutím opravíš)", "Recognised symbols (tap to correct)"))
                .font(.caption)
                .foregroundStyle(.secondary)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(found.sorted { $0.box.minX < $1.box.minX }) { detection in
                        Button {
                            correcting = detection
                        } label: {
                            VStack(spacing: 4) {
                                Image(decorative: detection.crop, scale: 1)
                                    .resizable()
                                    .scaledToFill()
                                    .frame(width: 64, height: 64)
                                    .clipShape(RoundedRectangle(cornerRadius: 10))
                                    .overlay(alignment: .topTrailing) {
                                        if detection.learned {
                                            Image(systemName: "graduationcap.circle.fill")
                                                .foregroundStyle(.white, Color.brandBlue)
                                                .offset(x: 6, y: -6)
                                        }
                                    }
                                Text(SymbolCatalog.info(for: detection.label)?.headline.text ?? detection.label)
                                    .font(.caption2)
                                    .lineLimit(2)
                                    .multilineTextAlignment(.center)
                                    .frame(width: 84)
                                    .foregroundStyle(.primary)
                            }
                        }
                    }
                }
                .padding(.top, 6)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func correct(_ detection: Detection, to label: String) {
        LearnedStore.shared.add(kind: .symbol, label: label, image: detection.crop)
        guard let index = detections?.firstIndex(where: { $0.id == detection.id }) else { return }
        if label == LearnedStore.notASymbol {
            detections?.remove(at: index)
        } else {
            detections?[index].label = label
            detections?[index].confidence = 1
            detections?[index].learned = true
        }
    }

    private func addManual(_ detection: Detection, as label: String) {
        LearnedStore.shared.add(kind: .symbol, label: label, image: detection.crop)
        guard label != LearnedStore.notASymbol else { return }
        var added = detection
        added.label = label
        added.confidence = 1
        added.learned = true
        detections?.append(added)
    }

    /// Ťuknutí do fotky: na existujícím rámečku otevře opravu, jinde vytvoří nový čtvereček.
    private func handleTap(at point: CGPoint, in size: CGSize, shown: [Detection]) {
        let normalized = CGPoint(x: point.x / size.width, y: point.y / size.height)
        if let hit = shown.first(where: { $0.box.contains(normalized) }) {
            correcting = hit
            return
        }
        guard let scanned else { return }
        // Nový čtvereček je stejně velký jako ostatní symboly na štítku.
        let widths = shown.map(\.box.width).sorted()
        let side = widths.isEmpty ? 0.14 : widths[widths.count / 2] * 1.1
        pendingManual = SymbolDetector.manualDetection(in: scanned, center: normalized, side: side)
    }

    /// Rámečky kolem rozpoznaných symbolů.
    @ViewBuilder private var boxes: some View {
        if let detections {
            let shown = LabelAnalysis(detections: detections).detections
            GeometryReader { geometry in
                Color.clear
                    .contentShape(Rectangle())
                    .onTapGesture(coordinateSpace: .local) { point in
                        handleTap(at: point, in: geometry.size, shown: shown)
                    }
                ForEach(shown) { detection in
                    let rect = CGRect(
                        x: detection.box.minX * geometry.size.width,
                        y: detection.box.minY * geometry.size.height,
                        width: detection.box.width * geometry.size.width,
                        height: detection.box.height * geometry.size.height
                    )
                    RoundedRectangle(cornerRadius: 4)
                        .stroke(detection.learned ? Color.green : Color.accentColor, lineWidth: 2)
                        .frame(width: rect.width, height: rect.height)
                        .position(x: rect.midX, y: rect.midY)
                        .allowsHitTesting(false)
                }
            }
        }
    }
}

/// Výběr správného významu symbolu. Oprava se uloží a příště se použije.
private struct CorrectionSheet: View {
    let detection: Detection
    let onPick: (String) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack(spacing: 14) {
                        Image(decorative: detection.crop, scale: 1)
                            .resizable()
                            .scaledToFill()
                            .frame(width: 72, height: 72)
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                        VStack(alignment: .leading, spacing: 4) {
                            Text(L("Aplikace si myslí:", "The app thinks:"))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text(SymbolCatalog.info(for: detection.label)?.headline.text
                                 ?? L("Nevím, vyber ze seznamu", "Not sure, pick from the list"))
                                .font(.headline)
                        }
                    }
                    Button(role: .destructive) {
                        pick(LearnedStore.notASymbol)
                    } label: {
                        Label(L("Tohle není symbol údržby", "This is not a care symbol"), systemImage: "trash")
                    }
                }

                ForEach(CareCategory.allCases) { category in
                    Section(category.title) {
                        ForEach(SymbolCatalog.labels(in: category), id: \.self) { label in
                            Button {
                                pick(label)
                            } label: {
                                HStack {
                                    Text(SymbolCatalog.info(for: label)?.headline.text ?? label)
                                        .foregroundStyle(.primary)
                                    Spacer()
                                    if label == detection.label {
                                        Image(systemName: "checkmark")
                                    }
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle(L("Co je to za symbol?", "What is this symbol?"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L("Zrušit", "Cancel")) { dismiss() }
                }
            }
        }
    }

    private func pick(_ label: String) {
        onPick(label)
        dismiss()
    }
}
