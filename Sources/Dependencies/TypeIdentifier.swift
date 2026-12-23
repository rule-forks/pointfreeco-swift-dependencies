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

struct TypeIdentifier: Hashable {
    let id: ObjectIdentifier
    #if DEBUG
        let base: Any.Type
    #endif

    init<T>(_ type: T.Type) {
        self.id = ObjectIdentifier(type)
        #if DEBUG
            self.base = type
        #endif
    }
}

extension TypeIdentifier {

    static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.id == rhs.id
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}
