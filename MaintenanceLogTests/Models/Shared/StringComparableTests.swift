import Testing
@testable import MaintenanceLog

@Suite struct StringComparableTests {
    @Test(arguments: ["おいる交換", "ｵｲﾙ交換", " オイル交換\n"]) func 書き方の違いをなくす(_ text: String) {
        #expect(text.comparable == "オイル交換".comparable)
    }

    @Test func 半角の濁点と英字の大小もそろえる() {
        #expect("ﾌﾞﾚｰｷﾊﾟｯﾄﾞ".comparable == "ブレーキパッド".comparable)
        #expect("ＡＢＣ".comparable == "abc".comparable)
        #expect("オイル交換".comparable != "オイル点検".comparable)
    }
}
