import SwiftUI

struct VehicleInfoView: View {
    @State private var state: VehicleInfoViewState
    private let delete: (Vehicle.ID) throws -> Void
    @Environment(\.scenePhase) private var scenePhase

    init(state: VehicleInfoViewState, delete: @escaping (Vehicle.ID) throws -> Void) {
        self.state = state
        self.delete = delete
    }

    var body: some View {
        List {
            if let vehicle = state.vehicle {
                HeaderSectionView(vehicle: vehicle, data: state.data)
                ServicesSectionView(services: state.services, odometer: state.odometer, vehicle: vehicle)
                SpecsSectionView(specs: state.specs, edit: state.editSpecs)
                VehicleSectionView(vehicle: vehicle, contents: state.contents, edit: state.editVehicle) { try delete(vehicle.id) }
            }
        }
        .onChange(of: scenePhase) { state.updateToday() }
        .navigationTitle("車体情報")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $state.specsForm) { SpecsFormView(state: $0) }
        .sheet(item: $state.vehicleForm) { VehicleFormView(state: $0) }
    }
}

private struct HeaderSectionView: View {
    let vehicle: Vehicle
    let data: (Attachment) -> Data?

    var body: some View {
        Section {
            if let photo = vehicle.photo {
                AttachmentImageView(photo, data: data)
                    .frame(height: 220)
                    .listRowInsets(EdgeInsets())
                    .accessibilityHidden(true)
            }
            Label(vehicle.name, systemImage: vehicle.kind.systemImage)
                .font(.title2.bold())
        }
    }
}

private struct ServicesSectionView: View {
    let services: [VehicleInfoViewState.Service]
    let odometer: Int?
    let vehicle: Vehicle

    var body: some View {
        Section {
            ForEach(services) { service in
                NavigationLink(value: HomeViewState.Route.record(service.id, of: vehicle.id)) { ServiceRowView(service: service) }
            }
        } header: {
            Text("次回の時期")
        } footer: {
            if services.isEmpty {
                if vehicle.kind.recordKinds.contains(.inspection) {
                    Text("法定点検を完了するか、整備に次回の目安を入れると、次の時期がここに出ます。")
                } else {
                    Text("整備に次回の目安を入れると、次の時期がここに出ます。")
                }
            } else if let odometer {
                Text("いまの走行距離は\(odometer) kmです。")
            }
        }
    }
}

private struct ServiceRowView: View {
    let service: VehicleInfoViewState.Service

    var body: some View {
        VStack(alignment: .leading) {
            switch service.next.subject {
            case .inspection(let kind): Text(kind.title)
            case .maintenance(let title): Text(title)
            }
            WrappingRowView {
                if let date = service.next.date { Text(date, format: .dateTime.year().month().day()) }
                if let odometer = service.next.odometer { Text("\(odometer) km") }
            }
            if service.isDue {
                Label("時期が来ています", systemImage: "exclamationmark.circle.fill")
                    .font(.subheadline.bold())
                    .foregroundStyle(.orange)
            }
            Text("前回 \(service.next.last, format: .dateTime.year().month().day())")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }
}

private struct SpecsSectionView: View {
    let specs: [Spec]
    let edit: () -> Void

    var body: some View {
        Section("覚え書き") {
            ForEach(specs) { spec in
                LabeledContent(spec.name) { ValueTextView(spec.value) }
            }
            Button("覚え書きを編集", systemImage: "pencil", action: edit)
        }
    }
}

private struct ValueTextView: View {
    let value: String

    init(_ value: String) { self.value = value }

    var body: some View {
        if value.isEmpty { Text("未記入").foregroundStyle(.tertiary) } else { Text(value) }
    }
}

private struct VehicleSectionView: View {
    let vehicle: Vehicle
    let contents: VehicleInfoViewState.Contents
    let edit: () -> Void
    let delete: () throws -> Void
    @State private var confirming = false
    @State private var failed = false

    var body: some View {
        Section("乗り物の設定") {
            LabeledContent("種類") { Text(vehicle.kind.title) }
            if vehicle.kind.recordKinds.contains(.inspection) {
                LabeledContent("車台番号") { ValueTextView(vehicle.frameNumber) }
                LabeledContent("ナンバー") { ValueTextView(vehicle.plateNumber) }
            }
            Button("乗り物を編集", systemImage: "pencil", action: edit)
            Button("乗り物を削除", systemImage: "trash", role: .destructive) { confirming = true }
                .listItemTint(.red)
                .confirmationDialog("\(vehicle.name)を削除しますか?", isPresented: $confirming, titleVisibility: .visible) {
                    Button("削除", role: .destructive) { do { try delete() } catch { failed = true } }
                } message: {
                    Text("この乗り物の記録\(contents.records)件も消えます。元には戻せません。")
                    if contents.hasInspectionRecord { Text("法定点検の記録簿は、記載した日から2年間の保存が必要です。") }
                }
                .alert("削除できませんでした", isPresented: $failed) {}
        }
    }
}

#if DEBUG
#Preview {
    let dependencies = Dependencies.sample()
    NavigationStack { VehicleInfoView(state: VehicleInfoViewState(dependencies, of: dependencies.vehicle.id)) { _ in } }
}
#endif
