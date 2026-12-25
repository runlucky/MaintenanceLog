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
        if let vehicle = state.vehicle {
            Form {
                HeaderSectionView(settings: state.settings, data: state.data)
                ServicesSectionView(services: state.services, odometer: state.odometer, vehicle: vehicle)
                SpecsSectionView(specs: state.specs)
                SettingsSectionsView(settings: state.settings, photoLoader: state.photoLoader)
                DeleteVehicleSectionView(name: vehicle.name, contents: state.contents) { try delete(vehicle.id) }
            }
            .scrollDismissesKeyboard(.immediately)
            .onChange(of: scenePhase) { state.updateToday() }
            .navigationTitle("車体情報")
            .navigationBarTitleDisplayMode(.inline)
            .autosaved(state.specs)
            .autosaved(state.settings)
        }
    }
}

private struct HeaderSectionView: View {
    @Bindable var settings: AutosaveViewState<Vehicle, Vehicle>
    let data: (Attachment) -> Data?

    var body: some View {
        Section {
            if let photo = settings.draft.photo {
                AttachmentImageView(photo, data: data)
                    .frame(height: 220)
                    .listRowInsets(EdgeInsets())
                    .accessibilityHidden(true)
            }
            Label {
                TextField("名前", text: $settings.draft.name, prompt: Text("必須"))
                    .accessibilityLabel("名前")
            } icon: {
                Image(systemName: settings.draft.kind.systemImage)
            }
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
    @Bindable var specs: AutosaveViewState<[Spec], [Spec]>
    @FocusState private var focus: Spec.ID?

    var body: some View {
        Section {
            ForEach($specs.draft) { $spec in
                VStack(alignment: .leading) {
                    TextField("項目名", text: $spec.name)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .focused($focus, equals: spec.id)
                        .accessibilityLabel("項目名")
                    TextField("値", text: $spec.value, prompt: Text("未記入"), axis: .vertical)
                        .accessibilityLabel(spec.name.isEmpty ? Text("値") : Text(spec.name))
                }
            }
            .onDelete { specs.draft.remove(atOffsets: $0) }
            .onMove { specs.draft.move(fromOffsets: $0, toOffset: $1) }
            Button("項目を追加", systemImage: "plus") {
                let spec = Spec()
                specs.draft.append(spec)
                focus = spec.id
            }
        } header: {
            Text("覚え書き")
        } footer: {
            Text("左へスワイプすると削除、長押しして動かすと並べ替えができます。")
        }
    }
}

private struct SettingsSectionsView: View {
    @Bindable var settings: AutosaveViewState<Vehicle, Vehicle>
    let photoLoader: AttachmentLoaderViewState

    var body: some View {
        Section("乗り物の設定") {
            Picker("種類", selection: $settings.draft.kind) {
                ForEach(VehicleKind.allCases, id: \.self) { Label($0.title, systemImage: $0.systemImage).tag($0) }
            }
            VehiclePhotoButtonsView(photo: $settings.draft.photo, loader: photoLoader)
        }

        if settings.draft.kind.recordKinds.contains(.inspection) {
            VehicleNumbersSectionView(frameNumber: $settings.draft.frameNumber, plateNumber: $settings.draft.plateNumber)
        }
    }
}

private struct DeleteVehicleSectionView: View {
    let name: String
    let contents: VehicleInfoViewState.Contents
    let delete: () throws -> Void
    @State private var confirming = false
    @State private var failed = false

    var body: some View {
        Section {
            Button("乗り物を削除", role: .destructive) { confirming = true }
                .confirmationDialog("\(name)を削除しますか?", isPresented: $confirming, titleVisibility: .visible) {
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
