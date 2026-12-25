import SwiftUI

struct StatsView: View {
    @State private var state: StatsViewState

    init(state: StatsViewState) { self.state = state }

    var body: some View {
        List {
            if let chart = state.fuelChart {
                Section("燃費") {
                    if chart.points.isEmpty {
                        Text("2回目の給油から、燃費のグラフが出ます。")
                            .foregroundStyle(.secondary)
                    } else {
                        Picker("グラフの線", selection: $state.trend) {
                            ForEach(FuelEconomy.Trend.allCases, id: \.self) { Text($0.title) }
                        }
                        .pickerStyle(.segmented)
                        FuelEconomyChartView(points: chart.points, line: chart.line, trend: state.trend)
                    }
                }
                .listRowSeparator(.hidden)
            }
            CostSectionView(costs: state.costs, year: $state.year)
        }
        .navigationTitle("グラフ・集計")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct CostSectionView: View {
    let costs: StatsViewState.Costs
    @Binding var year: Int

    var body: some View {
        Section("維持費") {
            Picker("年", selection: $year) {
                ForEach(costs.years, id: \.self) { Text("\($0, format: .number.grouping(.never))年") }
            }
            LabeledContent("合計") {
                Text(costs.total, format: .currency(code: "JPY"))
                    .font(.title2.bold())
                    .foregroundStyle(.primary)
            }
            ForEach(costs.amounts, id: \.kind) { kind, amount in
                LabeledContent {
                    Text(amount, format: .currency(code: "JPY"))
                } label: {
                    Label(kind.title, systemImage: kind.systemImage)
                }
            }
        }
    }
}

#if DEBUG
#Preview {
    let dependencies = Dependencies.sample()
    NavigationStack { StatsView(state: StatsViewState(dependencies, of: dependencies.vehicle.id)) }
}
#endif
