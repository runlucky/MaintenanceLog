import MapKit
import SwiftUI

struct RefuelingDetailView: View {
    @State private var state: RefuelingDetailViewState

    init(state: RefuelingDetailViewState) { self.state = state }

    var body: some View {
        if let refueling = state.refueling {
            List {
                Section {
                    if let kilometersPerLiter = state.kilometersPerLiter {
                        LabeledContent("燃費") { Text("\(kilometersPerLiter, format: .number.precision(.fractionLength(1))) km/L") }
                    }
                    LabeledContent("給油量") { Text("\(refueling.liters, format: .number) L") }
                    OdometerRowView(odometer: refueling.odometer, conflict: state.conflict)
                }
                Section {
                    LabeledContent("日付") { Text(refueling.date, format: .dateTime.year().month().day()) }
                    if let fuelType = refueling.fuelType {
                        LabeledContent("油種") { Text(fuelType.title) }
                    }
                    if let amount = refueling.amount {
                        LabeledContent("金額") { Text(amount, format: .currency(code: "JPY")) }
                    }
                }
                StationSectionView(name: refueling.station, coordinate: refueling.coordinate)
                DeleteSectionView(delete: state.delete)
            }
            .navigationTitle("給油")
            .toolbar { Button("編集", action: state.edit) }
            .sheet(item: $state.form) { RefuelingFormView(state: $0) }
        } else {
            DeletedRecordView()
        }
    }
}

private struct StationSectionView: View {
    let name: String
    let coordinate: Coordinate?

    var body: some View {
        if !name.isEmpty || coordinate != nil {
            Section("スタンド") {
                if !name.isEmpty { Text(name) }
                if let coordinate {
                    let center = CLLocationCoordinate2D(latitude: coordinate.latitude, longitude: coordinate.longitude)
                    Map(initialPosition: .camera(MapCamera(centerCoordinate: center, distance: 600))) {
                        Marker("給油した場所", systemImage: RecordKind.refueling.systemImage, coordinate: center)
                    }
                    .frame(height: 160)
                    .listRowInsets(EdgeInsets())
                }
            }
        }
    }
}

#if DEBUG
#Preview {
    let dependencies = Dependencies.sample()
    let id = dependencies.store.refuelings(of: dependencies.vehicle.id)[0].id
    NavigationStack { RefuelingDetailView(state: RefuelingDetailViewState(dependencies, id: id, of: dependencies.vehicle.id)) }
}
#endif
