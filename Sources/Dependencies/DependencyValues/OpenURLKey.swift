#if canImport(SwiftUI)
    import Dependencies_SwiftUI
    public import Foundation
    import IssueReporting

    extension DependencyValues {
        @available(iOS 14, macOS 11, tvOS 14, watchOS 7, *)
        public var openURL: OpenURLEffect {
            get { self[OpenURLKey.self] }
            set { self[OpenURLKey.self] = newValue }
        }
    }

    @available(iOS 14, macOS 11, tvOS 14, watchOS 7, *)
    private enum OpenURLKey: DependencyKey {
    }

    public struct OpenURLEffect: Sendable {
        private let handler: @Sendable (URL) async -> Bool

        public init(handler: @escaping @Sendable (URL) async -> Bool) {
            self.handler = handler
        }
    }

    @available(iOS 14, macOS 11, tvOS 14, watchOS 7, *)
    extension OpenURLKey {
        static let liveValue = OpenURLEffect { url in
            await openURL(url)
        }
        static let testValue = OpenURLEffect { _ in
            reportIssue(#"Unimplemented: @Dependency(\.openURL)"#)
            return false
        }
    }

    extension OpenURLEffect {

        @available(watchOS, unavailable)
        @discardableResult
        public func callAsFunction(_ url: URL) async -> Bool {
            await self.handler(url)
        }

        @_disfavoredOverload
        public func callAsFunction(_ url: URL) async {
            _ = await self.handler(url)
        }
    }
#endif
