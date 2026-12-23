import Foundation

/// 「項目名と値」の覚え書き
nonisolated struct Spec: Identifiable, Hashable, Sendable {
    var id = UUID()
    var name = ""
    var value = ""
}
