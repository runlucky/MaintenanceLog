import SwiftUI

/// 新しい整備の入力
struct MaintenanceFormView: View {
    let state: MaintenanceFormViewState
    @FocusState private var editingTitle: Bool

    var body: some View {
        FormSheetView("整備を記録", vehicleName: state.vehicleName, SaveOnClose(autosave: state.autosave, loading: state.photoLoader.loading)) {
            MaintenanceFieldsView(state: state, editingTitle: $editingTitle)
        }
        .task(id: state.id) { editingTitle = true }
    }
}

#if DEBUG
#Preview {
    let dependencies = Dependencies.sample()
    MaintenanceFormView(state: MaintenanceFormViewState(dependencies, of: dependencies.vehicle.id))
}
#endif
