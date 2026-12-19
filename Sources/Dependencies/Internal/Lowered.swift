import Dependency

enum Lowered {
}

extension Lowered {
    static func value<Value>(
        _ context: DependencyContext,
        _ read: (__Dependency.Values) -> Value
    ) -> Value {
        __Dependency.Scope.with(mode: context.mode) {
            read(__Dependency.Values())
        }
    }
}
