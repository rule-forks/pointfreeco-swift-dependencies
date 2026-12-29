import Dependency
import Environment_Dependency
import IssueReporting
import Synchronization

#if os(Windows)
    import WinSDK
#elseif canImport(Android)
    import Android
#elseif canImport(Glibc)
    import Glibc
#elseif canImport(Musl)
    import Musl
#endif

@_spi(Internals)
public final class CachedValues: Sendable {
    // SAFETY: dependencies are read synchronously, so no actor; it is held only to look and to store, never while a value is made.
    private let state = Mutex(State())
}

extension CachedValues {
    @TaskLocal static var own: Own?
    @TaskLocal private static var making: Set<CacheKey> = []

    static var bound: __DependencyContext.Root? {
        let root = __DependencyContext.root
        return root === __DependencyContext.Root.process || root === own?.root ? nil : root
    }

    public var cached: [CacheKey: CachedValue] {
        get { state.withLock { $0.preparations }.mapValues { CachedValue(preparationID: $0) } }
        set {
            let preparations = newValue.compactMapValues { $0.preparationID }
            state.withLock { $0.preparations = preparations }
        }
    }

    public func resetCache() {
        let (roots, prepared) = state.withLock { state in
            let dropped = (state.roots, state.prepared)
            state.preparations = [:]
            state.roots = [:]
            state.prepared = [:]
            return dropped
        }
        withExtendedLifetime(prepared) {
            for root in roots.values {
                root.clear()
            }
        }
    }

    private func rooted<R>(_ root: __DependencyContext.Root, _ cacheKey: CacheKey, _ operation: () -> R) -> R {
        guard cacheKey.root == nil else { return operation() }
        return Own(root: root).bound(operation)
    }

    private func found(_ cacheKey: CacheKey) -> __DependencyContext.Root? {
        CachedValues.bound ?? state.withLock { $0.roots[CachedValues.Owner(cacheKey.testIdentifier)] }
    }

    private func kept<Key: TestDependencyKey>(
        _ key: Key.Type,
        _ cacheKey: CacheKey,
        in root: __DependencyContext.Root?
    ) -> Key.Value? {
        #if DEBUG
            guard cacheKey.context != .live || key is any DependencyKey.Type else { return nil }
        #endif
        let current = __DependencyContext.root
        guard root === current, current.keeps(key, context: cacheKey.context) else { return nil }
        return read(key, context: cacheKey.context)
    }

    private func read<Key: TestDependencyKey>(_ key: Key.Type, context: DependencyContext) -> Key.Value {
        var values = __Dependency.Scope.current
        values.mode = context.mode
        return switch context {
        case .live: values[Slot<Key, Live>.self]
        case .preview: values[Slot<Key, Preview>.self]
        case .test: values[Slot<Key, Test>.self]
        }
    }

    func binding(for cacheKey: CacheKey) -> (root: __DependencyContext.Root?, isRead: Bool) {
        let bound = CachedValues.bound
        let mode = defaultContext.mode
        let isMaking = CachedValues.making.contains(cacheKey)
        return state.withLock { state in
            let root = state.root(for: cacheKey, bound: bound, mode: mode)
            let isRead =
                state.preparations[cacheKey] != nil
                || state.isRead(DependencyContextKey.self, cacheKey, in: root, isMaking: isMaking)
            return (cacheKey.root == nil ? root : nil, isRead)
        }
    }

    func prepare<Key: TestDependencyKey>(
        _ value: Key.Value,
        for key: Key.Type,
        cacheKey: CacheKey,
        preparationID: UInt64
    ) -> Bool {
        let bound = CachedValues.bound
        let mode = defaultContext.mode
        let isMaking = CachedValues.making.contains(cacheKey)
        var replaced: Key.Value?
        let isPrepared = state.withLock { state in
            let root = state.root(for: cacheKey, bound: bound, mode: mode)
            if let preparation = state.preparations[cacheKey] {
                guard preparation == preparationID else { return false }
            } else if cacheKey.context != .preview {
                guard !state.isRead(key, cacheKey, in: root, isMaking: isMaking) else { return false }
            }
            rooted(root, cacheKey) {
                Dependency::prepareDependencies { values in
                    switch cacheKey.context {
                    case .live: replaced = values.replace(Slot<Key, Live>.self, with: value)
                    case .preview: replaced = values.replace(Slot<Key, Preview>.self, with: value)
                    case .test: replaced = values.replace(Slot<Key, Test>.self, with: value)
                    }
                }
            }
            state.record(cacheKey, preparationID: preparationID, bound: bound)
            return true
        }
        withExtendedLifetime(replaced) {}
        return isPrepared
    }

    private func startReading<Key: TestDependencyKey>(
        _ key: Key.Type,
        _ cacheKey: CacheKey,
        in found: __DependencyContext.Root?
    ) -> (root: __DependencyContext.Root, isFirst: Bool) {
        let bound = CachedValues.bound
        let mode = defaultContext.mode
        let preparationID = DependencyValues.preparationID
        return state.withLock { state in
            let root = found ?? state.root(for: cacheKey, bound: bound, mode: mode)
            guard state.preparations[cacheKey] == nil, !root.keeps(key, context: cacheKey.context)
            else { return (root, false) }
            if let preparationID, state.reading[cacheKey] == nil {
                state.record(cacheKey, preparationID: preparationID, bound: bound)
            }
            state.reading[cacheKey, default: 0] += 1
            return (root, true)
        }
    }

    func value<Key: TestDependencyKey>(
        context: DependencyContext,
        for key: Key.Type,
        testIdentifier: TestContext.Testing.Test.ID?,
        fileID: StaticString = #fileID,
        filePath: StaticString = #filePath,
        function: StaticString = #function,
        line: UInt = #line,
        column: UInt = #column
    ) -> Key.Value {
        let cacheKey = CacheKey(id: TypeIdentifier(key), context: context, testIdentifier: testIdentifier)
        let found = found(cacheKey)
        if let kept = kept(key, cacheKey, in: found) {
            return kept
        }
        return withIssueContext(fileID: fileID, filePath: filePath, line: line, column: column) {
            #if DEBUG
                if context == .live,
                    !DependencyValues.isSetting,
                    state.withLock({ $0.preparations[cacheKey] }) == nil,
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

            let (root, isFirst) = startReading(key, cacheKey, in: found)
            guard isFirst else { return rooted(root, cacheKey) { read(key, context: context) } }
            defer { state.withLock { $0.finishReading(cacheKey) } }
            return CachedValues.$making.withValue(CachedValues.making.union([cacheKey])) {
                rooted(root, cacheKey) { read(key, context: context) }
            }
        }
    }
}

extension __DependencyContext.Root {
    func keeps<Key: TestDependencyKey>(_ key: Key.Type, context: DependencyContext) -> Bool {
        switch context {
        case .live: keeps(CachedValues.Slot<Key, CachedValues.Live>.self, mode: .live)
        case .preview: keeps(CachedValues.Slot<Key, CachedValues.Preview>.self, mode: .preview)
        case .test: keeps(CachedValues.Slot<Key, CachedValues.Test>.self, mode: .test)
        }
    }
}

extension __Dependency.Values {
    fileprivate mutating func replace<Key: __Dependency.Key>(_ key: Key.Type, with value: Key.Value) -> Key.Value? {
        let replaced = contains(key) ? self[key] : nil
        self[key] = value
        return replaced
    }
}
