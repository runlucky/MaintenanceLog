import SwiftUI

struct MaintenanceDetailView: View {
    @State private var state: MaintenanceFormViewState
    @FocusState private var editingTitle: Bool

    init(state: MaintenanceFormViewState) { self.state = state }

    var body: some View {
        if state.autosave.isDeleted {
            DeletedRecordView()
        } else {
            Form {
                MaintenanceFieldsView(state: state, editingTitle: $editingTitle)
                DeleteSectionView(delete: state.delete)
            }
            .scrollDismissesKeyboard(.immediately)
            .navigationTitle("整備")
            .navigationBarTitleDisplayMode(.inline)
            .autosaved(state.autosave)
        }
    }
}

#if DEBUG
#Preview {
    let dependencies = Dependencies.sample()
    let id = dependencies.store.maintenances(of: dependencies.vehicle.id)[0].id
    NavigationStack { MaintenanceDetailView(state: MaintenanceFormViewState(dependencies, editing: id, of: dependencies.vehicle.id)) }
}
#endif
