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
    enum Slot<Key: TestDependencyKey, Context>: __Dependency.Key {}
}

extension CachedValues.Slot {
    static var liveValue: Key.Value {
        ((Key.self as? any DependencyKey.Type)?.liveValue as? Key.Value) ?? Key.testValue
    }

    static var previewValue: Key.Value { Key.previewValue }

    static var testValue: Key.Value { Key.testValue }
}
