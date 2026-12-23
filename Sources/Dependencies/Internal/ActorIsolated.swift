public import ConcurrencyExtras

@available(*, deprecated)
@_documentation(visibility: private)
extension ActorIsolated {
    @available(
        *,
        deprecated,
        message: "Use the non-async version of 'withValue'."
    )
    public func withValue<T: Sendable>(
        _ operation: @Sendable (inout Value) async throws -> T
    ) async rethrows -> T where Value: Sendable {
        var value = self.value
        defer { self.value = value }
        return try await operation(&value)
    }
}
