import SwiftUI

/// 新しい給油の入力
struct RefuelingFormView: View {
    let state: RefuelingFormViewState
    @FocusState private var editingOdometer: Bool

    var body: some View {
        FormSheetView("給油を記録", vehicleName: state.vehicleName, SaveOnClose(autosave: state.autosave)) {
            RefuelingFieldsView(state: state, editingOdometer: $editingOdometer)
        }
        .task(id: state.id) { editingOdometer = true }
        .task(id: state.id) { await state.findStations() }
    }
}

#if DEBUG
#Preview {
    let dependencies = Dependencies.sample()
    RefuelingFormView(state: RefuelingFormViewState(dependencies, of: dependencies.vehicle.id))
}
#endif
