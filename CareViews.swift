import SwiftUI

/// Seznam kategorií údržby s pokyny, společný pro štítek i oděv.
struct CareSectionList: View {
    let sections: [CareSection]
    let emptyText: String

    var body: some View {
        VStack(spacing: 10) {
            ForEach(sections) { section in
                CareSectionRow(section: section, emptyText: emptyText)
            }
        }
    }
}

private struct CareSectionRow: View {
    let section: CareSection
    let emptyText: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: section.category.icon)
                .font(.title2)
                .frame(width: 36)
                .foregroundStyle(section.status.color)

            VStack(alignment: .leading, spacing: 6) {
                Text(section.category.title)
                    .font(.caption)
                    .foregroundStyle(.secondary)

                if section.instructions.isEmpty {
                    Text(emptyText)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                ForEach(section.instructions) { instruction in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(instruction.headline.text)
                            .font(.headline)
                        Text(instruction.detail.text)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            Spacer(minLength: 0)

            Image(systemName: section.status.icon)
                .foregroundStyle(section.status.color)
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16))
        .overlay(alignment: .leading) {
            UnevenRoundedRectangle(topLeadingRadius: 16, bottomLeadingRadius: 16)
                .fill(section.status.color)
                .frame(width: 5)
        }
    }
}

struct TipsView: View {
    let tips: [String]

    var body: some View {
        if !tips.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text(L("Tipy", "Tips"))
                    .font(.headline)
                ForEach(tips, id: \.self) { tip in
                    Label(tip, systemImage: "lightbulb")
                        .font(.subheadline)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
