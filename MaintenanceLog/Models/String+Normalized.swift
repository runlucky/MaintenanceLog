import Foundation

nonisolated extension String {
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }

    /// 前後の空白、全角と半角、大文字と小文字、ひらがなとカタカナの違いをなくしたもの
    var comparable: String {
        let folded = trimmed.folding(options: [.widthInsensitive, .caseInsensitive], locale: nil)
        return folded.applyingTransform(.hiraganaToKatakana, reverse: false) ?? folded
    }
}
