import SwiftUI

/// 状態は`@State`で持たない。持つと、シートが閉じきる前に次の入力を開いたときに、前の記録を上書きする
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
