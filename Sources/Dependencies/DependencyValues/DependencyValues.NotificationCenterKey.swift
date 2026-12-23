#if Foundation
    #if canImport(Foundation) && !os(WASI)
        public import Foundation

        extension DependencyValues {
            public var notificationCenter: NotificationCenter {
                get { self[NotificationCenterKey.self] }
                set { self[NotificationCenterKey.self] = newValue }
            }

            fileprivate enum NotificationCenterKey: DependencyKey {}
        }

        extension DependencyValues.NotificationCenterKey {
            static let liveValue = NotificationCenter.default

            static var testValue: NotificationCenter { NotificationCenter() }
        }
    #endif
#endif
