import SwiftUI

/// 法令や手引の文章。端末の言語が日本語でなくても、日本の字体で出す
struct JapaneseTextView: View {
    let text: String

    init(_ text: String) { self.text = text }

    var body: some View {
        Text(verbatim: text).typesettingLanguage(.init(languageCode: .japanese))
    }
}
