import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var apiKey = Keychain.loadAPIKey()

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    SecureField("sk-ant-…", text: $apiKey)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                } header: {
                    Text("Anthropic API klíč")
                } footer: {
                    Text("Klíč si vytvoříš na console.anthropic.com. Uloží se jen do Keychainu v tomhle telefonu a posílá se pouze na api.anthropic.com.")
                }
            }
            .navigationTitle("Nastavení")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Zrušit") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Uložit") {
                        Keychain.saveAPIKey(apiKey)
                        dismiss()
                    }
                }
            }
        }
    }
}
