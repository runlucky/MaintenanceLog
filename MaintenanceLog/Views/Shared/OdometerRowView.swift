import SwiftUI

/// 走行距離と、ほかの記録との食い違い
struct OdometerRowView: View {
    let odometer: Int
    let conflict: OdometerConflict?

    var body: some View {
        LabeledContent("走行距離") { Text("\(odometer) km") }
        if let conflict { OdometerConflictView(conflict: conflict) }
    }
}

struct OdometerConflictView: View {
    let conflict: OdometerConflict

    var body: some View {
        Label { Text(conflict.message) } icon: { Image(systemName: "exclamationmark.triangle").foregroundStyle(.orange) }
            .font(.subheadline)
    }
}
