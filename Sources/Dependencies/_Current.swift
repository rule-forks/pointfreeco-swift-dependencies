import Dependency
import Environment_Dependency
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

struct _Current: Sendable {
}

extension _Current {
    func get() -> DependencyValues {
        _ = testObserver
        var storage = __Dependency.Scope.current
        storage.mode = __Dependency.Scope.chosen
        return DependencyValues(storage: storage)
    }

    func read<R>(in dependencies: DependencyValues, _ operation: () -> R) -> R {
        let (own, mode) = dependencies.binding
        return bind(own, mode, dependencies, operation: operation)
    }

    @discardableResult
    func withValue<R>(
        _ valueDuringOperation: DependencyValues,
        operation: () throws -> R,
        file: String = #fileID,
        line: UInt = #line
    ) rethrows -> R {
        let (own, mode) = valueDuringOperation.binding
        return try bind(own.map { CachedValues.Own(root: $0.root) }, mode, valueDuringOperation, operation: operation)
    }

    @discardableResult
    func withValue<R>(
        _ valueDuringOperation: DependencyValues,
        operation: () async throws -> R,
        isolation: isolated (any Actor)? = #isolation,
        file: String = #fileID,
        line: UInt = #line
    ) async rethrows -> R {
        let (own, mode) = valueDuringOperation.binding
        guard let own else {
            return try await __Dependency.Scope.with(mode: mode, { $0 = valueDuringOperation.storage }, operation: operation)
        }
        return try await CachedValues.Own(root: own.root).bound {
            try await __Dependency.Scope.with(mode: mode, { $0 = valueDuringOperation.storage }, operation: operation)
        }
    }

    private func bind<R>(
        _ own: CachedValues.Own?,
        _ mode: __Dependency.Scope.Mode?,
        _ dependencies: DependencyValues,
        operation: () throws -> R
    ) rethrows -> R {
        guard let own else {
            return try __Dependency.Scope.with(mode: mode, { $0 = dependencies.storage }, operation: operation)
        }
        return try own.bound {
            try __Dependency.Scope.with(mode: mode, { $0 = dependencies.storage }, operation: operation)
        }
    }
}
