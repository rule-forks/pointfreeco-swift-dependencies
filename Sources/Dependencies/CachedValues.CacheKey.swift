import Dependency
import Environment_Dependency
public import IssueReporting

#if os(Windows)
    import WinSDK
#endif
#if !(os(Windows)) && (canImport(Android))
    import Android
#endif
#if !(os(Windows)) && !(canImport(Android)) && (canImport(Glibc))
    import Glibc
#endif
#if !(os(Windows)) && !(canImport(Android)) && !(canImport(Glibc)) && (canImport(Musl))
    import Musl
#endif

extension CachedValues {
    public struct CacheKey: Hashable, Sendable {
        let id: TypeIdentifier
        let context: DependencyContext
        let testIdentifier: TestContext.Testing.Test.ID?
        let root: ObjectIdentifier?

        init(
            id: TypeIdentifier,
            context: DependencyContext,
            testIdentifier: TestContext.Testing.Test.ID? = CacheKey.currentTestIdentifier
        ) {
            self.id = id
            self.context = context
            self.testIdentifier = testIdentifier
            self.root = CachedValues.bound.map { ObjectIdentifier($0) }
        }
    }
}

extension CachedValues.CacheKey {
    static var currentTestIdentifier: TestContext.Testing.Test.ID? {
        if let reading = CachedValues.own?.reading { return reading.testIdentifier }
        guard case .swiftTesting(.some(let testing)) = TestContext.current else { return nil }
        return testing.test.id
    }
}
