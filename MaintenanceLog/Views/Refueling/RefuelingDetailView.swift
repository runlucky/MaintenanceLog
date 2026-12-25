import SwiftUI

struct RefuelingDetailView: View {
    @State private var state: RefuelingFormViewState
    @FocusState private var editingOdometer: Bool

    init(state: RefuelingFormViewState) { self.state = state }

    var body: some View {
        if state.autosave.isDeleted {
            DeletedRecordView()
        } else {
            Form {
                RefuelingFieldsView(state: state, editingOdometer: $editingOdometer)
                DeleteSectionView(delete: state.delete)
            }
            .scrollDismissesKeyboard(.immediately)
            .navigationTitle("給油")
            .navigationBarTitleDisplayMode(.inline)
            .autosaved(state.autosave)
            .task { await state.findStations() }
        }
    }
}

#if DEBUG
#Preview {
    let dependencies = Dependencies.sample()
    let id = dependencies.store.refuelings(of: dependencies.vehicle.id)[0].id
    NavigationStack { RefuelingDetailView(state: RefuelingFormViewState(dependencies, editing: id, of: dependencies.vehicle.id)) }
}
#endif
