import Dependency
import Environment_Dependency
public import Foundation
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
    public struct CachedValue {
        let preparationID: Foundation.UUID?
    }
}
