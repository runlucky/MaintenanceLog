import Foundation
import Testing
@testable import MaintenanceLog

@Suite struct GroupedIntegerTests {
    @Test func 末尾の文字を消して桁区切りの位置がずれても読める() throws {
        let grouped = GroupedInteger().format(145_000)
        #expect(try GroupedInteger().parseStrategy.parse(grouped) == 145_000)
        #expect(try GroupedInteger().parseStrategy.parse(String(grouped.dropLast())) == 14_500)
        #expect(try GroupedInteger().parseStrategy.parse(String(grouped.dropLast(2))) == 1_450)
    }

    @Test(arguments: ["", "km"]) func 数字でないものは読まない(_ text: String) {
        #expect(throws: (any Error).self) { try GroupedInteger().parseStrategy.parse(text) }
    }
}
