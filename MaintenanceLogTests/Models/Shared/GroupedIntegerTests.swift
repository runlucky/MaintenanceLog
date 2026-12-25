import Foundation
import Testing
@testable import MaintenanceLog

@Suite struct GroupedIntegerTests {
    @Test(arguments: [(0, 145_000), (1, 14_500), (2, 1_450)]) func 末尾の文字を消して桁区切りの位置がずれても読める(_ removed: Int, _ expected: Int) throws {
        // arrange
        let text = String(GroupedInteger().format(145_000).dropLast(removed))

        // act
        let value = try GroupedInteger().parseStrategy.parse(text)

        // assert
        #expect(value == expected)
    }

    @Test(arguments: ["", "km"]) func 数字でないものは読まない(_ text: String) {
        // act & assert
        #expect(throws: (any Error).self) { try GroupedInteger().parseStrategy.parse(text) }
    }
}
