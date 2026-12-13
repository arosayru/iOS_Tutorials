import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss

    // Same key that LightItUpView reads
    @AppStorage("lightItUpRoundLength") private var roundLength = 60

    private let options = [30, 60, 90]

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Round length", selection: $roundLength) {
                        ForEach(options, id: \.self) { seconds in
                            Text("\(seconds)s").tag(seconds)
                        }
                    }
                    .pickerStyle(.segmented)
                } header: {
                    Text("Light It Up")
                } footer: {
                    Text("Levels change at 25%, 50% and 75% of the round.")
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}

#Preview {
    SettingsView()
}
