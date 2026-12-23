import SwiftUI

struct RecordFormView: View {
    let form: RecordForm

    var body: some View {
        switch form {
        case .refueling(let state): RefuelingFormView(state: state)
        case .maintenance(let state): MaintenanceFormView(state: state)
        case .inspection(let state): InspectionFormView(state: state)
        }
    }
}
