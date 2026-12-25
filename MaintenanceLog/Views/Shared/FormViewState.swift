import Foundation
import Observation

/// 「キャンセル」か「保存」で終える入力画面の状態
protocol FormViewState: AnyObject, Observable, Identifiable {
    var isEdited: Bool { get }
    var canSave: Bool { get }
    /// 保存する前に確かめてもらう食い違い
    var conflict: OdometerConflict? { get }
    func save() throws
}

extension FormViewState {
    var conflict: OdometerConflict? { nil }
}
