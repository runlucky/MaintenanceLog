import SwiftUI

struct RefuelingFormView: View {
    @Bindable var state: RefuelingFormViewState
    @FocusState private var editingOdometer: Bool

    var body: some View {
        FormSheetView(state.isNew ? "給油を記録" : "給油を編集", vehicleName: state.vehicleName, state) {
            Section {
                NumberFieldView("走行距離", value: $state.draft.odometer, unit: "km", isRequired: true)
                    .keyboardType(.numberPad)
                    .focused($editingOdometer)
                NumberFieldView("給油量", value: $state.draft.liters, unit: "L", isRequired: true)
                    .keyboardType(.decimalPad)
            } footer: {
                VStack(alignment: .leading) {
                    if let latest = state.latest, let odometer = latest.odometer {
                        Text("直近の走行距離は\(odometer) km(\(latest.date, format: .dateTime.year().month().day()))です。")
                    }
                    if let result = state.result {
                        Text("前回から\(result.distance) km、燃費は\(result.kilometersPerLiter, format: .number.precision(.fractionLength(1))) km/L")
                    }
                }
            }

            Section {
                DatePicker("日付", selection: $state.draft.date, in: ...state.today, displayedComponents: .date)
                Picker("油種", selection: $state.draft.fuelType) {
                    Text("選ばない").tag(FuelType?.none)
                    ForEach(FuelType.allCases, id: \.self) { Text($0.title).tag(Optional($0)) }
                }
                NumberFieldView("金額", value: $state.draft.amount, unit: "円")
                    .keyboardType(.numberPad)
            }

            StationSectionView(name: $state.draft.station, coordinate: $state.draft.coordinate, stations: state.stations, search: state.search)
        }
        .task(id: state.id) { if state.isNew { editingOdometer = true } }
        .task(id: state.id) { await state.findStations() }
    }
}

private struct StationSectionView: View {
    @Binding var name: String
    @Binding var coordinate: Coordinate?
    let stations: [Station]
    let search: RefuelingFormViewState.Search

    var body: some View {
        Section {
            TextField("店の名前", text: $name, prompt: Text("任意"))
                .accessibilityLabel("店の名前")
            if !stations.isEmpty {
                Menu("近くのスタンドから選ぶ") {
                    ForEach(stations) { station in
                        Button {
                            name = station.name
                        } label: {
                            Text(station.name)
                            Text("\(station.distance, format: .number.precision(.fractionLength(0))) m")
                        }
                    }
                }
            }
            if coordinate != nil {
                Button("地図の場所を消す", role: .destructive) { coordinate = nil }
            }
        } header: {
            Text("スタンド")
        } footer: {
            switch search {
            case .idle: EmptyView()
            case .searching: Label { Text("近くのスタンドを探しています") } icon: { ProgressView() }
            case .notFound: Text("近くにスタンドが見つかりませんでした。")
            case .failed: Text("近くのスタンドを探せませんでした。")
            case .denied: Text("位置情報を許可すると、近くのスタンドの名前が自動で入ります。")
            case .approximate: Text("設定で「正確な位置情報」をオンにすると、近くのスタンドの名前が自動で入ります。")
            }
        }
    }
}

#if DEBUG
#Preview {
    let dependencies = Dependencies.sample()
    RefuelingFormView(state: RefuelingFormViewState(dependencies, of: dependencies.vehicle.id))
}
#endif
