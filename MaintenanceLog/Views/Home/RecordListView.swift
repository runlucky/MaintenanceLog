import SwiftUI

struct RecordListView: View {
    let months: [HomeViewState.Month]
    let vehicleID: Vehicle.ID

    var body: some View {
        List(months) { month in
            Section {
                ForEach(month.rows) { row in
                    NavigationLink(value: HomeViewState.Route.record(row.id, of: vehicleID)) { RecordRowView(row: row) }
                }
            } header: {
                Text(month.id, format: .dateTime.year().month(.wide))
            }
        }
        .overlay {
            if months.isEmpty {
                ContentUnavailableView("まだ記録がありません", systemImage: "book.pages", description: Text("右下のボタンから記録を付けられます。"))
            }
        }
    }
}

private struct RecordRowView: View {
    let row: HomeViewState.Row
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        Label {
            (textSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading)) : AnyLayout(HStackLayout(alignment: .top))) {
                VStack(alignment: .leading) {
                    RecordTitleView(record: row.record)
                    WrappingRowView {
                        Text(row.record.date, format: .dateTime.month().day())
                        if let odometer = row.record.odometer { Text("\(odometer) km") }
                    }
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                VStack(alignment: textSize.isAccessibilitySize ? .leading : .trailing) {
                    if let kilometersPerLiter = row.kilometersPerLiter {
                        Text("\(kilometersPerLiter, format: .number.precision(.fractionLength(1))) km/L")
                    }
                    if case .inspection(let inspection) = row.record, !inspection.isCompleted {
                        Text("途中 \(inspection.filledCount)/\(inspection.items.count)").foregroundStyle(.orange)
                    }
                    if let amount = row.record.amount {
                        Text(amount, format: .currency(code: "JPY"))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        } icon: {
            Image(systemName: row.id.kind.systemImage)
        }
    }
}

private struct RecordTitleView: View {
    let record: Record

    var body: some View {
        switch record {
        case .refueling(let refueling): Text("給油 \(refueling.liters, format: .number) L")
        case .maintenance(let maintenance): Text(maintenance.title)
        case .inspection(let inspection): Text(inspection.kind.title)
        }
    }
}
