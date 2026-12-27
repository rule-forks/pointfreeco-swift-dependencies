import Dependency
import Environment_Dependency
import Foundation
import IssueReporting

#if os(Windows)
    import WinSDK
#elseif canImport(Android)
    import Android
#elseif canImport(Glibc)
    import Glibc
#elseif canImport(Musl)
    import Musl
#endif

public struct DependencyValues: Sendable {
    var storage: __Dependency.Values

    init(storage: __Dependency.Values) {
        self.storage = storage
    }

    public init() {
        self.storage = __Dependency.Values()
        self.cachedValues = CachedValues()
        _ = testObserver
    }

    package init(context: DependencyContext) {
        self.init()
        self.context = context
    }
}

extension DependencyValues {
    #if DEBUG
        @TaskLocal static var currentDependency = CurrentDependency()
        @TaskLocal static var isSetting = false
    #endif
}

let defaultContext: DependencyContext = {
    let environment = ProcessInfo.processInfo.environment
    var inferredContext: DependencyContext {
        switch __DependencyContext.detect() {
        case .live: .live
        case .preview: .preview
        case .test: .test
        }
    }

    guard let value = environment["SWIFT_DEPENDENCIES_CONTEXT"]
    else { return inferredContext }

    switch value {
    case "live":
        return .live

    case "preview":
        return .preview

    case "test":
        return .test

    default:
        reportIssue(
            """
            An environment value for SWIFT_DEPENDENCIES_CONTEXT was provided but did not match "live",
            "preview", or "test".

                SWIFT_DEPENDENCIES_CONTEXT = \(value.debugDescription)
            """
        )
        return inferredContext
    }
}()

extension DependencyContext {
    var mode: __Dependency.Scope.Mode {
        switch self {
        case .live: .live
        case .preview: .preview
        case .test: .test
        }
    }

    init(_ mode: __Dependency.Scope.Mode) {
        switch mode {
        case .live: self = .live
        case .preview: self = .preview
        case .test: self = .test
        }
    }
}

extension DependencyValues {
    var binding: (own: CachedValues.Own?, mode: __Dependency.Scope.Mode?) {
        let cachedValues = cachedValues
        let testIdentifier = CachedValues.CacheKey.currentTestIdentifier
        let cacheKey = CachedValues.CacheKey(
            id: TypeIdentifier(DependencyContextKey.self),
            context: defaultContext,
            testIdentifier: testIdentifier
        )
        let (root, isRead) = cachedValues.binding(for: cacheKey)
        let own = root.map { CachedValues.Own(root: $0, reading: CachedValues.Reading(testIdentifier: testIdentifier)) }
        if let mode = storage.mode {
            return (own, mode)
        }
        guard __Dependency.Scope.chosen != nil else { return (own, nil) }
        guard isRead else { return (own, defaultContext.mode) }
        let context = cachedValues.value(
            context: defaultContext,
            for: DependencyContextKey.self,
            testIdentifier: testIdentifier
        )
        return (own, context.mode)
    }
}

extension DependencyValues {
    public static var _current: DependencyValues {
        _Current().get()
    }
    @TaskLocal static var preparationID: UInt64?
    static var isPreparing: Bool {
        preparationID != nil
    }

    @_spi(Internals)
    public var cachedValues: CachedValues {
        get { storage.contains(CachedValues.Key.self) ? storage[CachedValues.Key.self] : CachedValues.Key.liveValue }
        set { storage[CachedValues.Key.self] = newValue }
    }

    @_disfavoredOverload
    public subscript<Key: TestDependencyKey>(type: Key.Type) -> Key.Value {
        get { self[type] }
        set { self[type] = newValue }
    }

    public subscript<Key: TestDependencyKey>(
        key: Key.Type,
        fileID fileID: StaticString = #fileID,
        filePath filePath: StaticString = #filePath,
        line line: UInt = #line,
        column column: UInt = #column,
        function function: StaticString = #function
    ) -> Key.Value {
        get {
            guard self.storage.contains(CachedValues.Slot<Key, CachedValues.Scoped>.self)
            else {
                let testIdentifier = CachedValues.CacheKey.currentTestIdentifier
                let context =
                    self.storage.mode.map(DependencyContext.init)
                    ?? self.cachedValues.value(
                        context: defaultContext,
                        for: DependencyContextKey.self,
                        testIdentifier: testIdentifier,
                        fileID: fileID,
                        filePath: filePath,
                        function: function,
                        line: line,
                        column: column
                    )

                switch context {
                case .live, .preview:
                    return self.cachedValues.value(
                        context: context,
                        for: Key.self,
                        testIdentifier: testIdentifier,
                        fileID: fileID,
                        filePath: filePath,
                        function: function,
                        line: line,
                        column: column
                    )

                case .test:
                    #if DEBUG
                        var currentDependency = Self.currentDependency
                        currentDependency.name = function
                        return Self.$currentDependency.withValue(currentDependency) {
                            cachedValues.value(
                                context: context,
                                for: Key.self,
                                testIdentifier: testIdentifier,
                                fileID: fileID,
                                filePath: filePath,
                                function: function,
                                line: line,
                                column: column
                            )
                        }
                    #else
                        return self.cachedValues.value(
                            context: context,
                            for: Key.self,
                            testIdentifier: testIdentifier,
                            fileID: fileID,
                            filePath: filePath,
                            function: function,
                            line: line,
                            column: column
                        )
                    #endif
                }
            }
            return self.storage[CachedValues.Slot<Key, CachedValues.Scoped>.self]
        }
        set {
            guard let preparationID = DependencyValues.preparationID else {
                self.storage[CachedValues.Slot<Key, CachedValues.Scoped>.self] = newValue
                return
            }
            let context = context
            let cacheKey = CachedValues.CacheKey(id: TypeIdentifier(key), context: context)
            guard cachedValues.prepare(newValue, for: key, cacheKey: cacheKey, preparationID: preparationID)
            else {
                if context != .preview {
                    #if DEBUG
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
                                    @Dependency(\(argument)) has already been accessed or prepared.

                                    \(dependencyDescription)

                                    A global dependency can only be prepared a single time and cannot be \
                                    accessed beforehand. Prepare dependencies as early as possible in the \
                                    lifecycle of your application.

                                    To temporarily override a dependency in your application, use \
                                    'withDependencies' to do so in a well-defined scope.
                                    """
                            }(),
                            fileID: DependencyValues.currentDependency.fileID ?? fileID,
                            filePath: DependencyValues.currentDependency.filePath ?? filePath,
                            line: DependencyValues.currentDependency.line ?? line,
                            column: DependencyValues.currentDependency.column ?? column
                        )
                    #endif
                }
                return
            }
        }
    }

    public static var live: Self {
        var values = Self()
        values.context = .live
        return values
    }

    public static var preview: Self {
        var values = Self()
        values.context = .preview
        return values
    }

    public static var test: Self {
        var values = Self()
        values.context = .test
        return values
    }

    func merging(_ other: Self) -> Self {
        var values = self
        let cachedValues = cachedValues
        values.storage = storage.merging(other.storage)
        if values.cachedValues !== cachedValues {
            values.cachedValues = cachedValues
        }
        return values
    }

    @_spi(Beta)
    @available(
        *,
        deprecated,
        message: "'resetCache' is no longer necessary for most (unparameterized) '@Test' cases"
    )
    public func resetCache() {
        cachedValues.resetCache()
    }
}

extension DependencyValues {
    @available(*, deprecated, message: "Use 'withDependencies' instead.")
    public static func withValue<Value, R>(
        _ keyPath: WritableKeyPath<DependencyValues, Value>,
        _ value: @autoclosure () -> Value,
        operation: () throws -> R
    ) rethrows -> R {
        try withDependencies {
            $0[keyPath: keyPath] = value()
        } operation: {
            try operation()
        }
    }

    @available(*, deprecated, message: "Use 'withDependencies' instead.")
    public static func withValue<Value, R: Sendable>(
        _ keyPath: WritableKeyPath<DependencyValues, Value>,
        _ value: @autoclosure () -> Value,
        operation: () async throws -> R
    ) async rethrows -> R {
        try await withDependencies {
            $0[keyPath: keyPath] = value()
        } operation: {
            try await operation()
        }
    }

    @available(*, deprecated, message: "Use 'withDependencies' instead.")
    public static func withValues<R>(
        _ updateValuesForOperation: (inout Self) throws -> Void,
        operation: () throws -> R
    ) rethrows -> R {
        try withDependencies(updateValuesForOperation, operation: operation)
    }

    @available(*, deprecated, message: "Use 'withDependencies' instead.")
    public static func withValues<R: Sendable>(
        _ updateValuesForOperation: (inout Self) throws -> Void,
        operation: () async throws -> R
    ) async rethrows -> R {
        try await withDependencies(updateValuesForOperation, operation: operation)
    }

    @available(*, deprecated, message: "Use 'withDependencies' instead.")
    public static func withTestValues<R>(
        _ updateValuesForOperation: (inout Self) throws -> Void,
        assert operation: () throws -> R
    ) rethrows -> R {
        try withDependencies(updateValuesForOperation, operation: operation)
    }

    @available(*, deprecated, message: "Use 'withDependencies' instead.")
    public static func withTestValues<R: Sendable>(
        _ updateValuesForOperation: (inout Self) async throws -> Void,
        assert operation: () async throws -> R
    ) async rethrows -> R {
        try await withDependencies(updateValuesForOperation, operation: operation)
    }
}
