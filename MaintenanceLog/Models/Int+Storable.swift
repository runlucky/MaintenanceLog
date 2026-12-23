nonisolated extension Int {
    /// 保存してよい数。負の数や、合計や次の時期の計算があふれて落ちるほど大きい数は保存しない
    var isStorable: Bool { (0...999_999_999).contains(self) }
}
