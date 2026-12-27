import Dependency
import IssueReporting

extension CachedValues {
    struct State {
        var preparations = [CacheKey: UInt64]()
        var roots = [CachedValues.Owner: __DependencyContext.Root]()
        var prepared = [ObjectIdentifier: __DependencyContext.Root]()
        var reading = [CacheKey: Int]()
    }
}

extension CachedValues.State {
    mutating func root(
        for cacheKey: CachedValues.CacheKey,
        bound: __DependencyContext.Root?,
        mode: __Dependency.Scope.Mode
    ) -> __DependencyContext.Root {
        if let bound {
            return bound
        }
        let owner = CachedValues.Owner(cacheKey.testIdentifier)
        if let root = roots[owner] {
            return root
        }
        let root = __DependencyContext.Root(mode: mode)
        roots[owner] = root
        return root
    }

    func isRead<Key: TestDependencyKey>(
        _ key: Key.Type,
        _ cacheKey: CachedValues.CacheKey,
        in root: __DependencyContext.Root,
        isMaking: Bool
    ) -> Bool {
        (reading[cacheKey] != nil && !isMaking) || root.keeps(key, context: cacheKey.context)
    }

    mutating func record(_ cacheKey: CachedValues.CacheKey, preparationID: UInt64, bound: __DependencyContext.Root?) {
        preparations[cacheKey] = preparationID
        if let bound {
            prepared[ObjectIdentifier(bound)] = bound
        }
    }

    mutating func finishReading(_ cacheKey: CachedValues.CacheKey) {
        guard let count = reading[cacheKey] else { return }
        reading[cacheKey] = count > 1 ? count - 1 : nil
    }
}
