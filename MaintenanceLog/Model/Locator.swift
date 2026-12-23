import Foundation

nonisolated struct Location: Hashable, Sendable {
    let coordinate: Coordinate
    /// 誤差(m)
    let accuracy: Double
}

protocol Locator {
    /// 現在地を測り、前より正確な値が出るたびに流す
    func locations() -> AsyncThrowingStream<Location, any Error>
}

nonisolated enum LocatorFailure: Error {
    case denied
    /// 「正確な位置情報」がオフで、数kmずれた値しか取れない
    case approximate
}
