extension AsyncStream {
    @available(*, deprecated, renamed: "makeStream(of:bufferingPolicy:)")
    @_documentation(visibility: private)
    public static func streamWithContinuation(
        _ elementType: Element.Type = Element.self,
        bufferingPolicy limit: Continuation.BufferingPolicy = .unbounded
    ) -> (stream: Self, continuation: Continuation) {
        Self.makeStream(of: elementType, bufferingPolicy: limit)
    }
}

extension AsyncStream where Element: Sendable {
    @available(
        *,
        deprecated,
        message: "Do not configure streams with a buffering policy 'limit' parameter."
    )
    @_documentation(visibility: private)
    public init<S: AsyncSequence & Sendable>(
        _ sequence: S,
        bufferingPolicy limit: Continuation.BufferingPolicy
    ) where S.Element == Element, S.Element: Sendable {
        self.init(bufferingPolicy: limit) { (continuation: Continuation) in
            let task = Task {
                do {
                    for try await element in sequence {
                        continuation.yield(element)
                    }
                    continuation.finish()
                } catch {
                    continuation.finish()
                }
            }
            continuation.onTermination =
                { _ in
                    task.cancel()
                }
        }
    }
}
