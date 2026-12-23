import MerryCore
import SwiftUI

/// Chooses what the app celebrates.
struct OccasionPicker: View {
    @Environment(OccasionStore.self) private var occasions

    var body: some View {
        @Bindable var occasions = occasions
        Picker(selection: $occasions.choice) {
            ForEach(OccasionChoice.allCases, id: \.self) { Text($0.name).tag($0) }
        } label: {
            Text("Celebrate")
            Text("Automatic means New Year from 27 December to 1 January and Christmas on every other day.")
        }
    }
}
