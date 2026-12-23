import SwiftUI

/// 横に並べ、入りきらなければ縦に並べる
struct WrappingRowView<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack { content }
            VStack(alignment: .leading) { content }
        }
    }
}
