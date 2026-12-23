#if canImport(SwiftUI)
    package import SwiftUI

    package func openURL(_ url: URL) async -> Bool {
        let stream = AsyncStream<Bool> { continuation in
            let task = Task { @MainActor in
                #if os(watchOS)
                    EnvironmentValues().openURL(url)
                    continuation.yield(true)
                    continuation.finish()
                #else
                    EnvironmentValues().openURL(url) { canOpen in
                        continuation.yield(canOpen)
                        continuation.finish()
                    }
                #endif
            }
            continuation.onTermination = { @Sendable _ in
                task.cancel()
            }
        }
        return await stream.first(where: { _ in true }) ?? false
    }
#endif
