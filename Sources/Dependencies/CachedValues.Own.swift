import Dependency

extension CachedValues {
    struct Own: Sendable {
        let root: __DependencyContext.Root
        var reading: Reading?
    }
}

extension CachedValues.Own {
    var isBound: Bool {
        guard let own = CachedValues.own, own.root === root else { return false }
        return reading == nil || own.reading != nil
    }
}

extension CachedValues.Own {
    func bound<R>(_ operation: () throws -> R) rethrows -> R {
        if root !== __DependencyContext.root {
            return try __DependencyContext.$root.withValue(root) { try bound(operation) }
        }
        guard !isBound else { return try operation() }
        return try CachedValues.$own.withValue(self, operation: operation)
    }

    func bound<R>(
        isolation: isolated (any Actor)? = #isolation,
        _ operation: () async throws -> R
    ) async rethrows -> R {
        if root !== __DependencyContext.root {
            return try await __DependencyContext.$root.withValue(root) {
                try await bound(isolation: isolation, operation)
            }
        }
        guard !isBound else { return try await operation() }
        return try await CachedValues.$own.withValue(self, operation: operation)
    }
}
