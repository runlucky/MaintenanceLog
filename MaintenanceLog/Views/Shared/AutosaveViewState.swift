import Foundation
import Observation

/// 自動で保存する入力。`Draft`は入力欄の内容、`Value`は保存する値
@Observable final class AutosaveViewState<Draft: Equatable, Value: Equatable> {
    struct Storage {
        /// 保存されている値
        let stored: () -> Value?
        /// `replacing`は、変更を始めたときに保存されていた値
        let save: (_ value: Value, _ replacing: Value?) throws -> Void
        let draft: (Value) -> Draft
        /// 必須の項目が足りないか、正しくない値があればnil
        let value: (Draft) -> Value?
    }

    var failed = false
    /// 新しい入力に、最初から入れておく値
    private var initial: Draft
    /// 入力した内容と、入力を始めたときに保存されていた値
    private var edited: (base: Value?, draft: Draft)? = nil
    private var removed: Draft? = nil
    private var isSaved: Bool
    private let isNew: Bool
    private let storage: Storage
    @ObservationIgnored private var saving: Task<Void, Never>? = nil

    /// 新しい入力は、途中の内容が記録に残らないように、`save()`を呼ぶまで保存しない
    init(_ initial: Draft, isNew: Bool, _ storage: Storage) {
        self.initial = initial
        self.isNew = isNew
        self.storage = storage
        isSaved = !isNew
    }

    // MARK: 入力

    var draft: Draft {
        get { removed ?? current.draft }
        set {
            guard newValue != draft, removed == nil, !isDeleted else { return }
            edited = (current.base, newValue)
            if !isNew { saveLater() }
        }
    }

    /// 保存していない変更がなければ、ほかの端末で変わった値に合わせる。
    /// 保存した値と同じあいだは入力した内容を返し、入力の途中で空白などが消えないようにする
    private var current: (base: Value?, draft: Draft) {
        let stored = storage.stored()
        if let edited, stored == edited.base || storage.value(edited.draft) != edited.base { return edited }
        return (stored, stored.map(storage.draft) ?? initial)
    }

    /// 最初から入れておく値を変える。自分で変えた欄は書き換えない
    func prefill<Field: Equatable>(_ field: WritableKeyPath<Draft, Field>, _ value: Field) {
        guard draft[keyPath: field] == initial[keyPath: field] else { return }
        initial[keyPath: field] = value
        edited?.draft[keyPath: field] = value
    }

    /// 必須の項目が足りないか、正しくない値があればnil
    var value: Value? { storage.value(draft) }

    /// 最初の内容から変えてある
    var isEdited: Bool { draft != initial }

    /// ほかの端末で消された
    var isDeleted: Bool { isSaved && removed == nil && storage.stored() == nil }

    // MARK: 保存

    /// 文字を打つたびに保存すると、iCloudへの送信が多くなりすぎる
    private func saveLater() {
        saving?.cancel()
        saving = Task {
            guard (try? await Task.sleep(for: .seconds(1))) != nil else { return }
            save()
        }
    }

    /// まだ保存していない変更を保存する
    func save() {
        saving?.cancel()
        guard removed == nil, !isDeleted, let edited, let value = storage.value(edited.draft), value != edited.base else { return }
        do {
            try storage.save(value, edited.base)
            self.edited = (value, edited.draft)
            isSaved = true
        } catch {
            failed = true
        }
    }

    /// 消したあとも、画面が閉じるまでは内容を出しておく
    func remove(_ delete: () throws -> Void) rethrows {
        let draft = draft
        try delete()
        saving?.cancel()
        removed = draft
    }
}
