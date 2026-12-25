import MapKit
import SwiftUI

/// 給油の入力欄
struct RefuelingFieldsView: View {
    @Bindable var state: RefuelingFormViewState
    @FocusState.Binding var editingOdometer: Bool

    var body: some View {
        Section {
            NumberFieldView("走行距離", value: $state.draft.odometer, unit: "km", isRequired: true)
                .keyboardType(.numberPad)
                .focused($editingOdometer)
            NumberFieldView("給油量", value: $state.draft.liters, unit: "L", isRequired: true)
                .keyboardType(.decimalPad)
            if let result = state.result {
                LabeledContent {
                    Text("\(result.kilometersPerLiter, format: .number.precision(.fractionLength(1))) km/L")
                } label: {
                    Text("燃費")
                    Text("前回から\(result.distance) km")
                }
            }
            // 走行距離を打っているあいだは、桁が足りないだけで食い違う
            if !editingOdometer, let conflict = state.conflict { OdometerConflictView(conflict: conflict) }
        } footer: {
            if let latest = state.latest, let odometer = latest.odometer {
                Text("直近の走行距離は\(odometer) km(\(latest.date, format: .dateTime.year().month().day()))です。")
            }
        }

        Section {
            DatePicker("日付", selection: $state.draft.date, in: ...max(state.draft.date, state.today), displayedComponents: .date)
            Picker("油種", selection: $state.draft.fuelType) {
                Text("選ばない").tag(FuelType?.none)
                ForEach(FuelType.allCases, id: \.self) { Text($0.title).tag(Optional($0)) }
            }
            NumberFieldView("金額", value: $state.draft.amount, unit: "円")
                .keyboardType(.numberPad)
        }

        Section {
            TextField("店の名前", text: $state.draft.station, prompt: Text("任意"))
                .accessibilityLabel("店の名前")
            if !state.stations.isEmpty {
                Menu("近くのスタンドから選ぶ") {
                    ForEach(state.stations) { station in
                        Button {
                            state.draft.station = station.name
                        } label: {
                            Text(station.name)
                            Text("\(station.distance, format: .number.precision(.fractionLength(0))) m")
                        }
                    }
                }
            }
            if !state.isNew, let coordinate = state.draft.coordinate {
                StationMapView(coordinate: coordinate)
                RemoveCoordinateButtonView(coordinate: $state.draft.coordinate)
            }
        } header: {
            Text("スタンド")
        } footer: {
            SearchStatusView(search: state.search)
        }
    }
}

private struct StationMapView: View {
    let coordinate: Coordinate

    var body: some View {
        let center = CLLocationCoordinate2D(latitude: coordinate.latitude, longitude: coordinate.longitude)
        Map(initialPosition: .camera(MapCamera(centerCoordinate: center, distance: 600))) {
            Marker("給油した場所", systemImage: RecordKind.refueling.systemImage, coordinate: center)
        }
        .frame(height: 160)
        .listRowInsets(EdgeInsets())
    }
}

private struct RemoveCoordinateButtonView: View {
    @Binding var coordinate: Coordinate?
    @State private var confirming = false

    var body: some View {
        Button("地図の場所を消す", role: .destructive) { confirming = true }
            .confirmationDialog("地図の場所を消しますか?", isPresented: $confirming, titleVisibility: .visible) {
                Button("削除", role: .destructive) { coordinate = nil }
            }
    }
}

private struct SearchStatusView: View {
    let search: RefuelingFormViewState.Search

    var body: some View {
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
