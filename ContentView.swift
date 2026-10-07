import PhotosUI
import SwiftUI

struct ContentView: View {
    private enum Phase {
        case idle
        case loading
        case result(CareResult)
        case failed(String)
    }

    @State private var phase: Phase = .idle
    @State private var image: UIImage?
    @State private var showCamera = false
    @State private var showSettings = false
    @State private var photoItem: PhotosPickerItem?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    if let image {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFit()
                            .frame(maxHeight: 220)
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }

                    switch phase {
                    case .idle:
                        intro
                    case .loading:
                        ProgressView("Čtu štítek…")
                            .padding(.vertical, 40)
                    case .result(let result):
                        ResultView(result: result)
                    case .failed(let message):
                        ContentUnavailableView {
                            Label("Nepovedlo se", systemImage: "exclamationmark.triangle")
                        } description: {
                            Text(message)
                        } actions: {
                            if image != nil {
                                Button("Zkusit znovu") { analyze() }
                            }
                        }
                    }
                }
                .padding()
            }
            .safeAreaInset(edge: .bottom) { actions }
            .navigationTitle("LaundryLabel")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showSettings = true
                    } label: {
                        Label("Nastavení", systemImage: "gearshape")
                    }
                }
            }
            .fullScreenCover(isPresented: $showCamera) {
                CameraPicker { picked in
                    image = picked
                    analyze()
                }
                .ignoresSafeArea()
            }
            .sheet(isPresented: $showSettings) {
                SettingsView()
            }
            .onChange(of: photoItem) { _, item in
                guard let item else { return }
                Task {
                    if let data = try? await item.loadTransferable(type: Data.self),
                       let picked = UIImage(data: data) {
                        image = picked
                        analyze()
                    } else {
                        phase = .failed("Fotku se nepodařilo načíst.")
                    }
                    photoItem = nil
                }
            }
            .onAppear {
                if Keychain.loadAPIKey().isEmpty {
                    showSettings = true
                }
            }
        }
    }

    private var intro: some View {
        ContentUnavailableView(
            "Vyfoť štítek z oblečení",
            systemImage: "tag",
            description: Text("Zjistíš, na kolik prát, jestli může do sušičky, jak žehlit a na co si dát pozor. Štítek foť zblízka a při dobrém světle.")
        )
        .padding(.top, 40)
    }

    private var actions: some View {
        HStack(spacing: 12) {
            if CameraPicker.isAvailable {
                Button {
                    showCamera = true
                } label: {
                    Label("Vyfotit štítek", systemImage: "camera.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
            }

            PhotosPicker(selection: $photoItem, matching: .images) {
                Label("Z galerie", systemImage: "photo")
                    .frame(maxWidth: CameraPicker.isAvailable ? nil : .infinity)
            }
            .buttonStyle(.bordered)
        }
        .controlSize(.large)
        .disabled(isLoading)
        .padding()
        .background(.bar)
    }

    private var isLoading: Bool {
        if case .loading = phase { return true }
        return false
    }

    private func analyze() {
        guard let image else { return }
        phase = .loading
        Task {
            do {
                let result = try await LabelAnalyzer().analyze(image: image, apiKey: Keychain.loadAPIKey())
                phase = .result(result)
            } catch let error as AnalyzerError {
                phase = .failed(error.localizedDescription)
                if case .missingKey = error { showSettings = true }
            } catch is URLError {
                phase = .failed("Nepodařilo se připojit. Zkontroluj internet a zkus to znovu.")
            } catch {
                phase = .failed(error.localizedDescription)
            }
        }
    }
}

private struct ResultView: View {
    let result: CareResult

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if !result.labelFound {
                Label("Štítek se nepodařilo přečíst", systemImage: "eye.slash")
                    .font(.headline)
                    .foregroundStyle(.orange)
            }

            Text(result.summary)
                .font(.body)

            if !result.material.isEmpty {
                Label(result.material, systemImage: "scissors")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            if result.labelFound {
                ForEach(result.sections) { section in
                    CareRow(section: section)
                }

                if !result.tips.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Tipy")
                            .font(.headline)
                        ForEach(result.tips, id: \.self) { tip in
                            Label(tip, systemImage: "lightbulb")
                                .font(.subheadline)
                        }
                    }
                    .padding(.top, 8)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct CareRow: View {
    let section: CareSection

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: section.icon)
                .font(.title2)
                .frame(width: 36)
                .foregroundStyle(section.item.status.color)

            VStack(alignment: .leading, spacing: 2) {
                Text(section.title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(section.item.status == .unknown && section.item.headline.isEmpty
                     ? "Na štítku není uvedeno" : section.item.headline)
                    .font(.headline)
                if !section.item.detail.isEmpty {
                    Text(section.item.detail)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer(minLength: 0)

            Image(systemName: section.item.status.icon)
                .foregroundStyle(section.item.status.color)
        }
        .padding(12)
        .background(.quaternary.opacity(0.5), in: RoundedRectangle(cornerRadius: 12))
    }
}

#Preview {
    ContentView()
}
