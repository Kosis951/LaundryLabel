import SwiftUI

/// O aplikaci: co se aplikace naučila od uživatele a z jakých dat vznikly modely.
struct AboutView: View {
    @ObservedObject private var store = LearnedStore.shared
    @ObservedObject private var wardrobe = WardrobeStore.shared
    @Environment(\.dismiss) private var dismiss
    @State private var confirmReset = false

    var body: some View {
        NavigationStack {
            List {
                Section {
                    LabeledContent(L("Opravené symboly", "Corrected symbols"), value: "\(store.count(of: .symbol))")
                    LabeledContent(L("Kusy v šatníku", "Items in wardrobe"), value: "\(wardrobe.items.count)")
                    LabeledContent(L("Oděvy, které poznám z fotky", "Garments I recognise from a photo"), value: "\(store.count(of: .garment))")
                    Button(L("Zapomenout všechno naučené", "Forget everything learned"), role: .destructive) {
                        confirmReset = true
                    }
                    .disabled(store.examples.isEmpty && wardrobe.items.isEmpty)
                } header: {
                    Text(L("Co jsem se od tebe naučil", "What I learned from you"))
                } footer: {
                    Text(L("Opravy a uložené kusy zůstávají jen v tomhle telefonu. Fotky se nikam neposílají.",
                           "Corrections and saved garments stay on this phone. Photos are never sent anywhere."))
                }

                Section {
                    Text(L("Symboly na štítku hledá a rozlišuje vlastní model natrénovaný v Create ML. Druh oděvu poznává druhý vlastní model spolu s rozpoznáváním vestavěným v iOS. Doporučení pro materiály jsou obecná, štítek má vždy přednost.",
                           "Label symbols are found and identified by a custom model trained in Create ML. Garment type comes from a second custom model plus iOS built-in recognition. Material advice is general; the label always takes precedence."))
                        .font(.subheadline)
                } header: {
                    Text(L("Jak to funguje", "How it works"))
                }

                Section {
                    Link(destination: Self.webPage(L("soukromi", "privacy"))) {
                        Label(L("Zásady ochrany soukromí", "Privacy Policy"), systemImage: "hand.raised")
                    }
                    Link(destination: Self.webPage(L("podpora", "support"))) {
                        Label(L("Podpora a kontakt", "Support & Contact"), systemImage: "envelope")
                    }
                } header: {
                    Text(L("Soukromí a podpora", "Privacy & Support"))
                }

                Section {
                    credit("Laundry labels – CareScan", "Public Domain, Roboflow Universe")
                    credit("laundry – Alexander Pitkin", "CC BY 4.0, Roboflow Universe")
                    credit(L("Symboly údržby GINETEX", "GINETEX care symbols"), "Public Domain, Wikimedia Commons")
                    credit("clothing-dataset – Alexey Grigorev", "CC0, GitHub")
                } header: {
                    Text(L("Trénovací data", "Training data"))
                }
            }
            .navigationTitle(L("O aplikaci", "About"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(L("Hotovo", "Done")) { dismiss() }
                }
            }
            .confirmationDialog(L("Opravdu všechno zapomenout?", "Really forget everything?"),
                                isPresented: $confirmReset, titleVisibility: .visible) {
                Button(L("Zapomenout", "Forget"), role: .destructive) {
                    store.reset()
                    wardrobe.removeAll()
                }
            }
        }
    }

    /// Stránka podpory a soukromí (zdroj je v docs/).
    private static func webPage(_ anchor: String) -> URL {
        URL(string: "https://kosis951.github.io/laundrylabel-web/#\(anchor)")!
    }

    private func credit(_ title: String, _ detail: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title)
            Text(detail)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}
