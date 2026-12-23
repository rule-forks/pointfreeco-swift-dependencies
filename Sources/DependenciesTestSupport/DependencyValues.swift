internal import Dependencies

extension DependencyValues {
    subscript<Existential, Concrete>(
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

    subscript<Key: TestDependencyKey, Concrete>(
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
