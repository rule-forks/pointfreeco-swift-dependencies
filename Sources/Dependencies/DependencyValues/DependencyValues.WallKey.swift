#if Foundation
    import Clock_Dependency
    public import Foundation
    import Time
    import Time_Dependency
    import Time_Foundation_Integration

    extension DependencyValues {
        public var date: DateGenerator {
            get {
                let wall = self[WallKey.self]
                return DateGenerator { Date(wall.now) }
            }
            set {
                let wall = Clock.Wall(read: {
                    do {
                        return try Time.Instant(newValue())
                    } catch {
                        return Time.Instant(secondsSinceUnixEpoch: 0)
                    }
                })
                self[WallKey.self] = wall
                if !DependencyValues.isPreparing { storage.now = wall }
            }
        }

        fileprivate enum WallKey: DependencyKey {}
    }

    extension DependencyValues.WallKey {
        static var liveValue: Clock.Wall { Lowered.value(.live) { $0.now } }

        static var previewValue: Clock.Wall { Lowered.value(.preview) { $0.now } }

        static var testValue: Clock.Wall { Lowered.value(.test) { $0.now } }
    }

    public struct DateGenerator: Sendable {
        private var generate: @Sendable () -> Date

        public init(_ generate: @escaping @Sendable () -> Date) {
            self.generate = generate
        }
    }

    extension DateGenerator {

        public static func constant(_ now: Date) -> Self {
            Self { now }
        }

        public var now: Date {
            get { self.generate() }
            set { self.generate = { newValue } }
        }

        public func callAsFunction() -> Date {
            self.generate()
        }
    }
#endif
