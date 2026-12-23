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

extension DependencyValues {
    fileprivate subscript<Existential, Concrete>(
        keyPath: KeyPath<DependencyValues, Existential>,
        as hashableType: HashableType<Concrete>
    ) -> Concrete {
        let existential = self[keyPath: keyPath]
        guard let value = existential as? Concrete
        else {
            var propertyDescription: String {
                if #available(macOS 13.3, iOS 16.4, watchOS 9.4, tvOS 16.4, *) {
                    String(keyPath.debugDescription.dropFirst(18))
                } else {
                    "/* property name */"
                }
            }
            castFailed(of: existential, to: Concrete.self, property: propertyDescription)
        }
        return value
    }

    fileprivate subscript<Key: TestDependencyKey, Concrete>(
        key key: HashableType<Key>,
        as _: HashableType<Concrete>
    ) -> Concrete {
        let existential = self[Key.self]
        guard let value = existential as? Concrete
        else {
            castFailed(of: existential, to: Concrete.self, key: Key.self)
        }
        return value
    }
}

private func castFailed(
    of existential: Any,
    to concrete: Any.Type,
    property: String,
    file: StaticString = #file,
    line: UInt = #line
) -> Never {
    fatalError(
        """
        Could not cast '\(type(of: existential))' to '\(concrete)'. Make sure to \
        override the dependency in your test or suite traits:

          @Suite(
            .dependencies {
              $0.\(property) = \(concrete)(/* ... */)
            }
          )
        """,
        file: file,
        line: line
    )
}

private func castFailed(
    of existential: Any,
    to concrete: Any.Type,
    key: Any.Type,
    file: StaticString = #file,
    line: UInt = #line
) -> Never {
    fatalError(
        """
        Could not cast '\(type(of: existential))' to '\(concrete)'. Make sure to \
        override the dependency in your test or suite traits:

          @Suite(
            .dependencies {
              $0.[\(key).self] = \(concrete)(/* ... */)
            }
          )
        """,
        file: file,
        line: line
    )
}
