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

struct _Current: Sendable {
}

extension _Current {
    func get() -> DependencyValues {
        _ = testObserver
        var storage = __Dependency.Scope.current
        storage.mode = __Dependency.Scope.chosen
        return DependencyValues(storage: storage)
    }

    @discardableResult
    func withValue<R>(
        _ valueDuringOperation: DependencyValues,
        operation: () throws -> R,
        file: String = #fileID,
        line: UInt = #line
    ) rethrows -> R {
        let (root, mode) = valueDuringOperation.binding
        guard let root else {
            return try __Dependency.Scope.with(mode: mode, { $0 = valueDuringOperation.storage }, operation: operation)
        }
        return try __DependencyContext.$root.withValue(root) {
            try CachedValues.$own.withValue(root) {
                try __Dependency.Scope.with(mode: mode, { $0 = valueDuringOperation.storage }, operation: operation)
            }
        }
    }

    @discardableResult
    func withValue<R>(
        _ valueDuringOperation: DependencyValues,
        operation: () async throws -> R,
        isolation: isolated (any Actor)? = #isolation,
        file: String = #fileID,
        line: UInt = #line
    ) async rethrows -> R {
        let (root, mode) = valueDuringOperation.binding
        guard let root else {
            return try await __Dependency.Scope.with(mode: mode, { $0 = valueDuringOperation.storage }, operation: operation)
        }
        return try await __DependencyContext.$root.withValue(root) {
            try await CachedValues.$own.withValue(root) {
                try await __Dependency.Scope.with(mode: mode, { $0 = valueDuringOperation.storage }, operation: operation)
            }
        }
    }
}
