#if Foundation
    import Clock_Dependency
    public import Foundation
    import Time
    import Time_Dependency
    import Time_Foundation_Integration

    extension DependencyValues {
        public var date: DateGenerator {
            get { self[DateGeneratorKey.self] }
            set {
                self[DateGeneratorKey.self] = newValue
                if !DependencyValues.isPreparing { storage.now = Clock.Wall(newValue) }
            }
        }

        fileprivate enum DateGeneratorKey: DependencyKey {}
    }

    extension DependencyValues.DateGeneratorKey {
        static var liveValue: DateGenerator { DateGenerator(Lowered.value(.live) { $0.now }) }

        static var previewValue: DateGenerator { DateGenerator(Lowered.value(.preview) { $0.now }) }

        static var testValue: DateGenerator { DateGenerator(Lowered.value(.test) { $0.now }) }
    }

    extension Clock.Wall {
        fileprivate convenience init(_ date: DateGenerator) {
            self.init(read: {
                do {
                    return try Time.Instant(date())
                } catch {
                    return Time.Instant(secondsSinceUnixEpoch: 0)
                }
            })
        }
    }

    public struct DateGenerator: Sendable {
        private var generate: @Sendable () -> Date

        public init(_ generate: @escaping @Sendable () -> Date) {
            self.generate = generate
        }
    }

    extension DateGenerator {
        fileprivate init(_ wall: Clock.Wall) {
            self.init { Date(wall.now) }
        }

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
