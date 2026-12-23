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
}
