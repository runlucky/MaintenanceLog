import SwiftUI

struct HomeView: View {
    @State private var state: HomeViewState

    init(state: HomeViewState) { self.state = state }

    var body: some View {
        switch state.content {
        case .registration: RegistrationScreenView(state: state.registration())
        case .records(let vehicle): RecordsScreenView(state: state, vehicle: vehicle)
        case .unreadable: UnreadableView(retry: state.retry)
        }
    }
}

/// `registration()`は呼ぶたびに新しい状態を作るので、最初の1つを持ち続けて、入力中の内容が消えないようにする
private struct RegistrationScreenView: View {
    @State private var state: VehicleFormViewState

    init(state: VehicleFormViewState) { self.state = state }

    var body: some View { VehicleFormView(state: state) }
}

private struct RecordsScreenView: View {
    @Bindable var state: HomeViewState
    let vehicle: Vehicle

    var body: some View {
        NavigationStack(path: $state.path) {
            RecordListView(months: state.months, vehicleID: vehicle.id)
                .id(vehicle.id)
                .navigationTitle(vehicle.name)
                .navigationBarTitleDisplayMode(.inline)
                .toolbarTitleMenu { VehicleMenuView(vehicles: state.vehicles, selection: $state.selection, add: state.addVehicle) }
                .toolbar {
                    // 同じ場所に2つ置くと、名前の長い乗り物では「…」に隠れる
                    ToolbarItem(placement: .topBarTrailing) {
                        NavigationLink(value: HomeViewState.Route.stats(vehicle.id)) { Label("グラフ・集計", systemImage: "chart.xyaxis.line") }
                    }
                    ToolbarItem(placement: .topBarPinnedTrailing) {
                        NavigationLink(value: HomeViewState.Route.vehicleInfo(vehicle.id)) { Label("車体情報", systemImage: "info.circle") }
                    }
                    AddRecordButtons(kinds: vehicle.kind.recordKinds, state: state)
                }
                .navigationDestination(for: HomeViewState.Route.self) { route in
                    RouteView(route: route, state: state)
                        .id(route)
                }
        }
        // 選んだことにしておかないと、同期で古い乗り物が届いたときに、開いている一覧が入れ替わる
        .onChange(of: vehicle.id, initial: true) { state.selection = vehicle.id }
        .sheet(item: $state.recordForm) { RecordFormView(form: $0) }
        .sheet(item: $state.vehicleForm) { VehicleFormView(state: $0) }
    }
}

private struct RouteView: View {
    let route: HomeViewState.Route
    let state: HomeViewState

    var body: some View {
        switch route {
        case .record(let id, let vehicleID): RecordDetailView(detail: state.detail(of: id, vehicleID))
        case .stats(let vehicleID): StatsView(state: state.stats(of: vehicleID))
        case .vehicleInfo(let vehicleID): VehicleInfoView(state: state.vehicleInfo(of: vehicleID), delete: state.deleteVehicle)
        }
    }
}

private struct VehicleMenuView: View {
    let vehicles: [Vehicle]
    @Binding var selection: Vehicle.ID?
    let add: () -> Void

    var body: some View {
        Picker("乗り物", selection: $selection) {
            ForEach(vehicles) { Label($0.name, systemImage: $0.kind.systemImage).tag(Optional($0.id)) }
        }
        .pickerStyle(.inline)
        Button("乗り物を追加", systemImage: "plus", action: add)
    }
}

/// 右下に並ぶ「給油」と「その他の記録」
private struct AddRecordButtons: ToolbarContent {
    let kinds: [RecordKind]
    let state: HomeViewState

    var body: some ToolbarContent {
        ToolbarSpacer(.flexible, placement: .bottomBar)
        ToolbarItem(placement: .bottomBar) {
            let others = kinds.filter { $0 != .refueling }
            if let kind = others.first, others.count == 1 {
                Button(kind.title, systemImage: "plus") { state.add(kind) }
            } else {
                Menu("その他の記録", systemImage: "plus") {
                    ForEach(others, id: \.self) { AddRecordButtonView(kind: $0, state: state) }
                }
            }
        }
        if kinds.contains(.refueling) {
            ToolbarSpacer(.fixed, placement: .bottomBar)
            ToolbarItem(placement: .bottomBar) {
                Button("給油を記録", systemImage: RecordKind.refueling.systemImage) { state.add(.refueling) }
                    .buttonStyle(.glassProminent)
            }
        }
    }
}

private struct AddRecordButtonView: View {
    let kind: RecordKind
    let state: HomeViewState

    var body: some View {
        if kind == .inspection, let inspection = state.unfinishedInspection {
            Button("法定点検の続き", systemImage: kind.systemImage) { state.resume(inspection) }
        } else {
            Button(kind.title, systemImage: kind.systemImage) { state.add(kind) }
        }
    }
}

#if DEBUG
#Preview("一覧") { HomeView(state: HomeViewState(.sample())) }

#Preview("最初の登録") { HomeView(state: HomeViewState(.empty())) }
#endif
