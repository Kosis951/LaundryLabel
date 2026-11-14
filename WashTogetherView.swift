import SwiftUI

/// Rozdělí vybrané kusy do praček: podle barvy, programu a toho, co snese sušička.
struct WashTogetherView: View {
    let items: [WardrobeItem]

    private var plan: WashPlan { WashPlan(items) }

    var body: some View {
        let plan = plan
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text(summary(plan))
                    .font(.headline)
                    .frame(maxWidth: .infinity, alignment: .leading)

                ForEach(Array(plan.loads.enumerated()), id: \.element.id) { index, load in
                    LoadCard(number: index + 1, load: load)
                }

                if !plan.handWash.isEmpty {
                    SeparateCard(
                        icon: "hands.and.sparkles", tint: .orange,
                        title: L("Prát ručně", "Hand wash"),
                        text: L("Tyhle kusy do pračky nedávej. Vlažná voda, jemný prostředek, nemačkat a nekroutit.",
                                "Keep these out of the machine. Lukewarm water, mild detergent, don’t wring or twist."),
                        items: plan.handWash)
                }
                if !plan.noWash.isEmpty {
                    SeparateCard(
                        icon: "xmark.circle.fill", tint: .red,
                        title: L("Neprat ve vodě", "Do not wash in water"),
                        text: L("Podle pokynů tyhle kusy do vody nepatří. Svěř je čistírně nebo je jen vyvětrej.",
                                "According to the care instructions these don’t go in water. Take them to a cleaner or just air them."),
                        items: plan.noWash)
                }

                Text(L("Počítám s nejpřísnějším pokynem ze všech kusů v pračce. Když si nejsi jistý, řiď se štítkem.",
                       "I always use the strictest instruction of all items in a load. If in doubt, follow the label."))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            .padding()
            .readableWidth(820)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle(L("Co prát spolu", "Wash together"))
        .navigationBarTitleDisplayMode(.inline)
    }

    private func summary(_ plan: WashPlan) -> String {
        let loads = plan.loads.count
        let loadsText = switch loads {
        case 0: L("Do pračky nic", "Nothing for the machine")
        case 1: L("Všechno zvládneš v jedné pračce", "Everything fits in one load")
        case 2...4: L("Rozděl to do \(loads) praček", "Split into \(loads) loads")
        default: L("Rozděl to do \(loads) praček", "Split into \(loads) loads")
        }
        let extra = plan.handWash.count + plan.noWash.count
        return extra == 0 ? loadsText : loadsText + L(", \(extra) zvlášť", ", \(extra) separately")
    }
}

private struct LoadCard: View {
    let number: Int
    let load: WashLoad

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                Image(systemName: "washer.fill")
                    .font(.title2)
                    .foregroundStyle(.white)
                    .frame(width: 48, height: 48)
                    .background(LinearGradient.brand, in: Circle())
                VStack(alignment: .leading, spacing: 2) {
                    Text(L("Pračka \(number)", "Load \(number)"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(load.colors.map(\.name).joined(separator: " + "))
                        .font(.title3.weight(.bold))
                }
                Spacer()
                HStack(spacing: -6) {
                    ForEach(load.colors) { color in
                        Circle()
                            .fill(color.swatch)
                            .overlay(Circle().strokeBorder(.secondary.opacity(0.4)))
                            .frame(width: 22, height: 22)
                    }
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                row(icon: "thermometer.medium", status: .allowed,
                    text: load.temperature.map { L("Max. \($0) °C", "Max \($0) °C") } ?? L("Teplota neznámá, raději 30 °C", "Unknown temperature, use 30 °C"),
                    detail: load.cycle.name.prefix(1).uppercased() + load.cycle.name.dropFirst())
                dryerRow
                if load.noBleach {
                    row(icon: "drop.triangle", status: .forbidden, text: L("Bez bělidla", "No bleach"), detail: nil)
                }
            }

            ItemChips(items: load.items)

            ForEach(load.notes, id: \.self) { note in
                Label(note, systemImage: "lightbulb")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .stitchedCard()
    }

    @ViewBuilder private var dryerRow: some View {
        if load.notForDryer.count == load.items.count {
            row(icon: "dryer", status: .forbidden, text: L("Do sušičky nic, sušit na vzduchu", "Nothing in the dryer, air dry"), detail: nil)
        } else if !load.notForDryer.isEmpty {
            row(icon: "dryer", status: .caution,
                text: L("Před sušičkou vyndej:", "Take out before the dryer:"),
                detail: load.notForDryer.map(\.name).joined(separator: ", "))
        } else if let dryer = load.dryer {
            row(icon: "dryer", status: dryer == .low ? .caution : .allowed,
                text: dryer == .low ? L("Sušička na nízkou teplotu", "Tumble dry low") : L("Sušička je v pořádku", "Tumble dry is fine"),
                detail: nil)
        } else {
            row(icon: "dryer", status: .unknown,
                text: L("U sušičky si nejsem jistý", "Not sure about the dryer"),
                detail: L("Některý kus to nemá na štítku. Raději suš na vzduchu.", "Some items don’t say. Air dry to be safe."))
        }
    }

    private func row(icon: String, status: CareStatus, text: String, detail: String?) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon)
                .frame(width: 24)
                .foregroundStyle(status.color)
            VStack(alignment: .leading, spacing: 1) {
                Text(text).font(.subheadline.weight(.semibold))
                if let detail {
                    Text(detail).font(.subheadline).foregroundStyle(.secondary)
                }
            }
        }
    }
}

private struct SeparateCard: View {
    let icon: String
    let tint: Color
    let title: String
    let text: String
    let items: [WardrobeItem]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(title, systemImage: icon)
                .font(.title3.weight(.bold))
                .foregroundStyle(tint)
            Text(text)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            ItemChips(items: items)
        }
        .stitchedCard()
    }
}

/// Malé náhledy kusů v pračce.
private struct ItemChips: View {
    let items: [WardrobeItem]

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(items) { item in
                    VStack(spacing: 4) {
                        WardrobePhoto(item: item)
                            .frame(width: 64, height: 64)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        Text(item.name)
                            .font(.caption2)
                            .lineLimit(2)
                            .multilineTextAlignment(.center)
                            .frame(width: 76)
                    }
                }
            }
        }
    }
}
