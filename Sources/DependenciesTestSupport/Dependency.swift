public import Dependencies

extension Dependency {
    public init<T>(
        _ keyPath: any KeyPath<DependencyValues, T> & Sendable,
        as type: Value.Type,
        fileID: StaticString = #fileID,
        filePath: StaticString = #filePath,
        line: UInt = #line,
        column: UInt = #column
    ) {
        self.init(
            \.[
                keyPath,
                as: HashableType<Value>(
                    fileID: fileID,
                    filePath: filePath,
                    line: line,
                    column: column
                )
            ],
            fileID: fileID,
            filePath: filePath,
            line: line,
            column: column
        )
    }

    public init<Key: TestDependencyKey>(
        _ key: Key.Type,
        as type: Value.Type,
        fileID: StaticString = #fileID,
        filePath: StaticString = #filePath,
        line: UInt = #line,
        column: UInt = #column
    ) {
        self.init(
            \DependencyValues.[
                key: HashableType<Key>(fileID: fileID, filePath: filePath, line: line, column: column),
                as: HashableType<Value>(fileID: fileID, filePath: filePath, line: line, column: column)
            ],
            fileID: fileID,
            filePath: filePath,
            line: line,
            column: column
        )
    }
}
