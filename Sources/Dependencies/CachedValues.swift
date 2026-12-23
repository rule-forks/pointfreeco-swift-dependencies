import Dependency
import Environment_Dependency
public import Foundation
public import IssueReporting

#if os(Windows)
    import WinSDK
#elseif canImport(Android)
    import Android
#elseif canImport(Glibc)
    import Glibc
#elseif canImport(Musl)
    import Musl
#endif

// SAFETY: `lock` guards `cached`, `roots` and `prepared`; this package holds it at every use, as SPI users must.
@_spi(Internals)
public final class CachedValues: @unchecked Sendable {
    public struct CacheKey: Hashable, Sendable {
        let id: TypeIdentifier
        let context: DependencyContext
        let testIdentifier: TestContext.Testing.Test.ID?
        let root: ObjectIdentifier?

        init(id: TypeIdentifier, context: DependencyContext) {
            self.id = id
            self.context = context
            self.root = CachedValues.bound.map { ObjectIdentifier($0) }
            switch TestContext.current {
            case .swiftTesting(.some(let testing)):
                self.testIdentifier = testing.test.id

            default:
                self.testIdentifier = nil
            }
        }
    }

    enum Key: __Dependency.Key {
        static let liveValue = CachedValues()
    }

    public struct CachedValue {
        let preparationID: Foundation.UUID?
    }

    enum Scoped {}
    enum Live {}
    enum Preview {}
    enum Test {}

    enum Slot<Key: TestDependencyKey, Context>: __Dependency.Key {
        static var liveValue: Key.Value {
            ((Key.self as? any DependencyKey.Type)?.liveValue as? Key.Value) ?? Key.testValue
        }
        static var previewValue: Key.Value { Key.previewValue }
        static var testValue: Key.Value { Key.testValue }
    }

    @TaskLocal static var own: __DependencyContext.Root?

    static var bound: __DependencyContext.Root? {
        let root = __DependencyContext.root
        return root === __DependencyContext.Root.process || root === own ? nil : root
    }

    // SAFETY: dependencies are read synchronously, so no actor; recursive, as making one value may read another.
    public let lock = NSRecursiveLock()
    public var cached = [CacheKey: CachedValue]()
    private var roots = [TestContext.Testing.Test.ID?: __DependencyContext.Root]()
    private var prepared = [ObjectIdentifier: __DependencyContext.Root]()

    public func resetCache() {
        lock.lock()
        defer { lock.unlock() }
        cached = [:]
        prepared = [:]
        let roots = self.roots
        self.roots = [:]
        for root in roots.values {
            root.clear()
        }
    }

    func root(for cacheKey: CacheKey) -> __DependencyContext.Root {
        if let bound = CachedValues.bound {
            return bound
        }
        if let root = roots[cacheKey.testIdentifier] {
            return root
        }
        let root = __DependencyContext.Root(mode: defaultContext.mode)
        roots[cacheKey.testIdentifier] = root
        return root
    }

    func rooted<R>(_ cacheKey: CacheKey, _ operation: () throws -> R) rethrows -> R {
        let root = root(for: cacheKey)
        guard cacheKey.root == nil else { return try operation() }
        return try __DependencyContext.$root.withValue(root) {
            try CachedValues.$own.withValue(root, operation: operation)
        }
    }

    func keeps<Key: TestDependencyKey>(_ key: Key.Type, cacheKey: CacheKey) -> Bool {
        let root = root(for: cacheKey)
        return switch cacheKey.context {
        case .live: root.keeps(Slot<Key, Live>.self, mode: .live)
        case .preview: root.keeps(Slot<Key, Preview>.self, mode: .preview)
        case .test: root.keeps(Slot<Key, Test>.self, mode: .test)
        }
    }

    func prepare<Key: TestDependencyKey>(_ value: Key.Value, for key: Key.Type, cacheKey: CacheKey) {
        rooted(cacheKey) {
            Dependency::prepareDependencies {
                switch cacheKey.context {
                case .live: $0[Slot<Key, Live>.self] = value
                case .preview: $0[Slot<Key, Preview>.self] = value
                case .test: $0[Slot<Key, Test>.self] = value
                }
            }
        }
        record(cacheKey)
    }

    private func record(_ cacheKey: CacheKey) {
        cached[cacheKey] = CachedValue(preparationID: DependencyValues.preparationID)
        if let bound = CachedValues.bound {
            prepared[ObjectIdentifier(bound)] = bound
        }
    }

    func value<Key: TestDependencyKey>(
        context: DependencyContext,
        for key: Key.Type,
        fileID: StaticString = #fileID,
        filePath: StaticString = #filePath,
        function: StaticString = #function,
        line: UInt = #line,
        column: UInt = #column
    ) -> Key.Value {
        lock.lock()
        defer { lock.unlock() }

        return withIssueContext(fileID: fileID, filePath: filePath, line: line, column: column) {
            let cacheKey = CacheKey(id: TypeIdentifier(key), context: context)
            #if DEBUG
                if context == .live,
                    !DependencyValues.isSetting,
                    cached[cacheKey]?.preparationID == nil,
                    !(key is any DependencyKey.Type)
                {
                    reportIssue(
                        {
                            var dependencyDescription = ""
                            if let fileID = DependencyValues.currentDependency.fileID,
                                let line = DependencyValues.currentDependency.line
                            {
                                dependencyDescription.append(
                                    """
                                      Location:
                                        \(fileID):\(line)

                                    """
                                )
                            }
                            dependencyDescription.append(
                                Key.self == Key.Value.self
                                    ? """
                                      Dependency:
                                        \(typeName(Key.Value.self))
                                    """
                                    : """
                                      Key:
                                        \(typeName(Key.self))
                                      Value:
                                        \(typeName(Key.Value.self))
                                    """
                            )

                            var argument: String {
                                "\(function)" == "subscript(key:)"
                                    ? "\(typeName(Key.self)).self"
                                    : "\\.\(function)"
                            }
                            return """
                                @Dependency(\(argument)) has no live implementation, but was accessed from a live \
                                context.

                                \(dependencyDescription)

                                To fix you can do one of two things:

                                • Conform '\(typeName(Key.self))' to the 'DependencyKey' protocol by providing \
                                a live implementation of your dependency, and make sure that the conformance is \
                                linked with this current application.

                                • Override the implementation of '\(typeName(Key.self))' using \
                                'withDependencies'. This is typically done at the entry point of your \
                                application, but can be done later too.
                                """
                        }(),
                        fileID: DependencyValues.currentDependency.fileID ?? fileID,
                        filePath: DependencyValues.currentDependency.filePath ?? filePath,
                        line: DependencyValues.currentDependency.line ?? line,
                        column: DependencyValues.currentDependency.column ?? column
                    )
                }
            #endif

            var values = __Dependency.Scope.current
            values.mode = context.mode
            let isFirstRead =
                DependencyValues.isPreparing && cached[cacheKey] == nil && !keeps(Key.self, cacheKey: cacheKey)
            let value = rooted(cacheKey) {
                switch context {
                case .live: values[Slot<Key, Live>.self]
                case .preview: values[Slot<Key, Preview>.self]
                case .test: values[Slot<Key, Test>.self]
                }
            }
            if isFirstRead {
                record(cacheKey)
            }
            return value
        }
    }
}
