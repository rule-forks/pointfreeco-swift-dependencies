#if canImport(SwiftUI)
    public import SwiftUI
#endif

package struct HashableType<T>: Hashable, Sendable {
    package let fileID: StaticString
    package let filePath: StaticString
    package let line: UInt
    package let column: UInt
    package init(fileID: StaticString, filePath: StaticString, line: UInt, column: UInt) {
        self.fileID = fileID
        self.filePath = filePath
        self.line = line
        self.column = column
    }
}

extension HashableType {
    package static func == (lhs: Self, rhs: Self) -> Bool {
        true
    }
    package func hash(into hasher: inout Hasher) {
        hasher.combine(ObjectIdentifier(T.self))
    }
}
