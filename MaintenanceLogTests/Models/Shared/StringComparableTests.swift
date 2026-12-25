import Testing
@testable import MaintenanceLog

@Suite struct StringComparableTests {
    @Test(arguments: [
        ("おいる交換", "オイル交換"), ("ｵｲﾙ交換", "オイル交換"), (" オイル交換\n", "オイル交換"),
        ("ﾌﾞﾚｰｷﾊﾟｯﾄﾞ", "ブレーキパッド"), ("ＡＢＣ", "abc"),
    ]) func 書き方の違いをなくす(_ text: String, _ expected: String) {
        // act
        let comparable = text.comparable

        // assert
        #expect(comparable == expected.comparable)
    }

    @Test func 違う言葉は区別する() {
        // act
        let comparable = "オイル交換".comparable

        // assert
        #expect(comparable != "オイル点検".comparable)
    }
}
