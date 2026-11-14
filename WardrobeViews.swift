import SwiftUI

/// Šatník: mřížka uložených kusů. V režimu výběru se z nich dá spočítat, co prát spolu.
struct WardrobeView: View {
    @ObservedObject private var store = WardrobeStore.shared
    @State private var selecting: Bool
    @State private var selection: Set<UUID> = []
    @State private var showPlan = false
    @State private var confirmDelete = false
    @State private var opened: UUID?

    init(startSelecting: Bool = false) {
        _selecting = State(initialValue: startSelecting)
    }

    private let columns = [GridItem(.adaptive(minimum: 158, maximum: 240), spacing: 14)]

    var body: some View {
        Group {
            if store.items.isEmpty {
                ContentUnavailableView {
                    Label(L("Šatník je prázdný", "Your wardrobe is empty"), systemImage: "hanger")
                } description: {
                    Text(L("Vyfoť štítek nebo oděv a ve výsledku ťukni na „Uložit do šatníku“. Pak tu uvidíš svoje kusy a spočítám, co můžeš prát spolu.",
                           "Scan a label or a garment and tap “Save to wardrobe” in the result. Your pieces will show up here and I’ll work out what can be washed together."))
                }
            } else {
                ScrollView {
                    if selecting {
                        Text(L("Vyber kusy, které chceš prát, a ťukni na „Co prát spolu“.",
                               "Pick the items you want to wash and tap “What to wash together”."))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal)
                            .padding(.top, 8)
                    }
                    LazyVGrid(columns: columns, spacing: 14) {
                        ForEach(store.items) { item in
                            if selecting {
                                Button { toggle(item.id) } label: {
                                    WardrobeTile(item: item, selected: selection.contains(item.id))
                                }
                                .buttonStyle(.plain)
                            } else {
                                Button { opened = item.id } label: {
                                    WardrobeTile(item: item, selected: false)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    .padding()
                    .frame(maxWidth: 1100)
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(L("Můj šatník", "My wardrobe"))
        .navigationDestination(item: $opened) { id in
            WardrobeItemView(id: id)
        }
        .navigationDestination(isPresented: $showPlan) {
            WashTogetherView(items: store.items.filter { selection.contains($0.id) })
        }
        .toolbar {
            if !store.items.isEmpty {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(selecting ? L("Hotovo", "Done") : L("Vybrat", "Select")) {
                        selecting.toggle()
                        selection = []
                    }
                }
            }
        }
        .safeAreaInset(edge: .bottom) {
            if selecting {
                selectionBar
            }
        }
        .confirmationDialog(L("Smazat vybrané kusy ze šatníku?", "Delete the selected items?"),
                            isPresented: $confirmDelete, titleVisibility: .visible) {
            Button(L("Smazat", "Delete"), role: .destructive) {
                store.remove(selection)
                selection = []
            }
        }
    }

    /// Spodní lišta ve výběru: smazat, vybrat vše a hlavní akce „Co prát spolu“.
    private var selectionBar: some View {
        HStack(spacing: 10) {
            Button(role: .destructive) {
                confirmDelete = true
            } label: {
                Image(systemName: "trash")
                    .frame(width: 22, height: 22)
            }
            .buttonStyle(.bordered)
            .disabled(selection.isEmpty)
            .accessibilityLabel(L("Smazat", "Delete"))

            Button(selection.count == store.items.count ? L("Nic", "None") : L("Vše", "All")) {
                selection = selection.count == store.items.count ? [] : Set(store.items.map(\.id))
            }
            .buttonStyle(.bordered)

            Button {
                showPlan = true
            } label: {
                Label(L("Co prát spolu", "Wash together") + (selection.isEmpty ? "" : " (\(selection.count))"),
                      systemImage: "washer.fill")
                    .lineLimit(1)
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .disabled(selection.isEmpty)
        }
        .buttonBorderShape(.capsule)
        .controlSize(.large)
        .padding(.horizontal)
        .padding(.vertical, 10)
        .background(.bar)
    }

    private func toggle(_ id: UUID) {
        if selection.contains(id) { selection.remove(id) } else { selection.insert(id) }
    }
}

/// Dlaždice kusu v mřížce.
private struct WardrobeTile: View {
    let item: WardrobeItem
    let selected: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            WardrobePhoto(item: item)
                .frame(height: 140)
                .frame(maxWidth: .infinity)
                .clipShape(RoundedRectangle(cornerRadius: 14))
                .overlay(alignment: .topTrailing) {
                    if selected {
                        Image(systemName: "checkmark.circle.fill")
                            .font(.title2)
                            .foregroundStyle(.white, Color.brandBlue)
                            .padding(8)
                    }
                }
            HStack(spacing: 6) {
                Circle()
                    .fill(item.color.swatch)
                    .overlay(Circle().strokeBorder(.secondary.opacity(0.4)))
                    .frame(width: 12, height: 12)
                Text(item.name)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
            }
            Text(item.profile.summary)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .padding(10)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20))
        .overlay {
            RoundedRectangle(cornerRadius: 20)
                .strokeBorder(selected ? Color.brandBlue : .clear, lineWidth: 3)
        }
        .contentShape(RoundedRectangle(cornerRadius: 20))
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

/// Fotka kusu, nebo ikona, když fotka chybí.
struct WardrobePhoto: View {
    let item: WardrobeItem

    var body: some View {
        if let photo = WardrobeStore.shared.photo(for: item.id) {
            Color.clear.overlay {
                Image(uiImage: photo).resizable().scaledToFill()
            }
            .clipped()
        } else {
            ZStack {
                LinearGradient.brand
                Image(systemName: item.fromLabel ? "tag.fill" : "tshirt.fill")
                    .font(.largeTitle)
                    .foregroundStyle(.white)
            }
        }
    }
}

/// Detail kusu: fotka, název, barva a pokyny k údržbě.
struct WardrobeItemView: View {
    let id: UUID
    @ObservedObject private var store = WardrobeStore.shared
    @Environment(\.dismiss) private var dismiss
    @State private var confirmDelete = false

    var body: some View {
        if let item = store.items.first(where: { $0.id == id }) {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    WardrobePhoto(item: item)
                        .frame(height: 260)
                        .frame(maxWidth: .infinity)
                        .clipShape(RoundedRectangle(cornerRadius: 16))

                    VStack(alignment: .leading, spacing: 12) {
                        TextField(L("Název", "Name"), text: binding(item, \.name))
                            .font(.title2.weight(.bold))
                        ColorGroupPicker(selection: binding(item, \.color))
                        Label(item.fromLabel ? L("Pokyny ze štítku", "Instructions from the label")
                                             : L("Obecné pokyny podle materiálu", "General advice for the material"),
                              systemImage: item.fromLabel ? "tag" : "tshirt")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                    .stitchedCard()

                    CareSectionList(sections: CareSection.sections(from: item.instructions),
                                    emptyText: L("Na štítku nebylo", "Not on the label"))

                    Button(role: .destructive) {
                        confirmDelete = true
                    } label: {
                        Label(L("Odebrat ze šatníku", "Remove from wardrobe"), systemImage: "trash")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                    .buttonBorderShape(.capsule)
                }
                .padding()
                .readableWidth()
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle(item.name)
            .navigationBarTitleDisplayMode(.inline)
            .confirmationDialog(L("Odebrat ze šatníku?", "Remove from wardrobe?"),
                                isPresented: $confirmDelete, titleVisibility: .visible) {
                Button(L("Odebrat", "Remove"), role: .destructive) {
                    dismiss()
                    store.remove([id])
                }
            }
        }
    }

    private func binding<Value>(_ item: WardrobeItem, _ keyPath: WritableKeyPath<WardrobeItem, Value>) -> Binding<Value> {
        Binding(
            get: { store.items.first { $0.id == id }?[keyPath: keyPath] ?? item[keyPath: keyPath] },
            set: { value in
                var updated = store.items.first { $0.id == id } ?? item
                updated[keyPath: keyPath] = value
                store.update(updated)
            }
        )
    }
}

/// Výběr barvy kusu (bílé / světlé / barevné / tmavé).
struct ColorGroupPicker: View {
    @Binding var selection: ColorGroup

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(L("Barva (pro třídění prádla)", "Colour (for sorting laundry)"))
                .font(.caption)
                .foregroundStyle(.secondary)
            HStack(spacing: 8) {
                ForEach(ColorGroup.allCases) { group in
                    Button {
                        selection = group
                    } label: {
                        HStack(spacing: 6) {
                            Circle()
                                .fill(group.swatch)
                                .overlay(Circle().strokeBorder(.secondary.opacity(0.4)))
                                .frame(width: 14, height: 14)
                            Text(group.name)
                                .font(.subheadline.weight(.medium))
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 7)
                        .background(selection == group ? Color.brandBlue.opacity(0.15) : Color(.tertiarySystemFill), in: Capsule())
                        .overlay(Capsule().strokeBorder(selection == group ? Color.brandBlue : .clear, lineWidth: 1.5))
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(selection == group ? .isSelected : [])
                }
            }
        }
    }
}

/// Uložení výsledku skenu do šatníku: název a barva.
struct SaveToWardrobeSheet: View {
    let draft: WardrobeItem
    let photo: UIImage?
    let onSaved: () -> Void

    @State private var name: String
    @State private var color: ColorGroup
    @Environment(\.dismiss) private var dismiss

    init(draft: WardrobeItem, photo: UIImage?, onSaved: @escaping () -> Void) {
        self.draft = draft
        self.photo = photo
        self.onSaved = onSaved
        _name = State(initialValue: draft.name)
        _color = State(initialValue: draft.color)
    }

    var body: some View {
        NavigationStack {
            Form {
                if let photo {
                    Section {
                        Image(uiImage: photo)
                            .resizable()
                            .scaledToFill()
                            .frame(height: 180)
                            .frame(maxWidth: .infinity)
                            .clipped()
                            .listRowInsets(EdgeInsets())
                    }
                }
                Section(L("Název", "Name")) {
                    TextField(L("Třeba „Modrý svetr“", "e.g. “Blue jumper”"), text: $name)
                }
                Section {
                    ColorGroupPicker(selection: $color)
                } footer: {
                    Text(L("Podle barvy a pokynů ti pak spočítám, co můžeš prát spolu.",
                           "I’ll use the colour and care instructions to work out what can be washed together."))
                }
            }
            .navigationTitle(L("Uložit do šatníku", "Save to wardrobe"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(L("Zrušit", "Cancel")) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(L("Uložit", "Save")) {
                        var item = draft
                        item.name = name.trimmingCharacters(in: .whitespaces).isEmpty ? draft.name : name
                        item.color = color
                        WardrobeStore.shared.add(item, photo: photo)
                        onSaved()
                        dismiss()
                    }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}

extension View {
    /// Na iPadu drží obsah v čitelné šířce uprostřed obrazovky.
    func readableWidth(_ width: CGFloat = 720) -> some View {
        frame(maxWidth: width).frame(maxWidth: .infinity)
    }
}
