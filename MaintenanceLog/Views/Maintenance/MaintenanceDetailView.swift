import SwiftUI

struct MaintenanceDetailView: View {
    @State private var state: MaintenanceDetailViewState

    init(state: MaintenanceDetailViewState) { self.state = state }

    var body: some View {
        if let maintenance = state.maintenance {
            List {
                Section {
                    LabeledContent("日付") { Text(maintenance.date, format: .dateTime.year().month().day()) }
                    if let odometer = maintenance.odometer {
                        OdometerRowView(odometer: odometer, conflict: state.conflict)
                    }
                    if let amount = maintenance.amount {
                        LabeledContent("金額") { Text(amount, format: .currency(code: "JPY")) }
                    }
                }
                if !maintenance.memo.isEmpty {
                    Section("メモ") { Text(maintenance.memo).textSelection(.enabled) }
                }
                if !maintenance.photos.isEmpty {
                    Section("写真") { AttachmentStripView(maintenance.photos, data: state.data) }
                }
                if maintenance.interval != ServiceInterval() {
                    Section("次回の目安") {
                        if let distance = maintenance.interval.distance {
                            LabeledContent("距離") { Text("\(distance) km") }
                        }
                        if let months = maintenance.interval.months {
                            LabeledContent("期間") { Text("\(months)か月") }
                        }
                    }
                }
                DeleteSectionView(delete: state.delete)
            }
            .navigationTitle(maintenance.title)
            .toolbar { Button("編集", action: state.edit) }
            .sheet(item: $state.form) { MaintenanceFormView(state: $0) }
        } else {
            DeletedRecordView()
        }
    }
}

#if DEBUG
#Preview {
    let dependencies = Dependencies.sample()
    let id = dependencies.store.maintenances(of: dependencies.vehicle.id)[0].id
    NavigationStack { MaintenanceDetailView(state: MaintenanceDetailViewState(dependencies, id: id, of: dependencies.vehicle.id)) }
}
#endif
