import SwiftUI

struct RecordDetailView: View {
    let detail: RecordDetail

    var body: some View {
        switch detail {
        case .refueling(let state): RefuelingDetailView(state: state)
        case .maintenance(let state): MaintenanceDetailView(state: state)
        case .inspection(let state): InspectionDetailView(state: state)
        }
    }
}
