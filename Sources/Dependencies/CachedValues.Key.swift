import Dependency
import Environment_Dependency
import IssueReporting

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
    enum Key: __Dependency.Key {}
}

extension CachedValues.Key {
    static let liveValue = CachedValues()
}
