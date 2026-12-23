#if Foundation
    public import Foundation
    import IETF_RFC_4122_Dependency

    extension DependencyValues {
        public var uuid: UUIDGenerator {
            get { self[UUIDGeneratorKey.self] }
            set {
                self[UUIDGeneratorKey.self] = newValue
                if !DependencyValues.isPreparing { storage.uuid = IETF.RFC.`4122`.UUID.Generator(newValue) }
            }
        }

        fileprivate enum UUIDGeneratorKey: DependencyKey {}
    }

    extension DependencyValues.UUIDGeneratorKey {
        static var liveValue: UUIDGenerator { UUIDGenerator(Lowered.value(.live) { $0.uuid }) }
    }

    extension IETF.RFC.`4122`.UUID.Generator {
        fileprivate init(_ uuid: UUIDGenerator) {
            self.init { IETF.RFC.`4122`.UUID(bytes: uuid().uuid) }
        }
    }

    public struct UUIDGenerator: Sendable {
        private let generate: @Sendable () -> UUID

        public init(_ generate: @escaping @Sendable () -> UUID) {
            self.generate = generate
        }
    }

    extension UUIDGenerator {
        fileprivate init(_ generator: IETF.RFC.`4122`.UUID.Generator) {
            self.init { UUID(uuid: generator().bytes) }
        }

        public static func constant(_ uuid: UUID) -> Self {
            Self { uuid }
        }

        public static var incrementing: Self {
            Self(IETF.RFC.`4122`.UUID.Generator.incrementing)
        }

        public func callAsFunction() -> UUID {
            self.generate()
        }
    }

    extension UUID {
        public init(_ intValue: Int) {
            let isNegative = intValue < 0
            let intValue = isNegative ? -intValue : intValue
            let bits = UInt64(intValue)
            func byte(_ shift: UInt64) -> UInt8 { UInt8(truncatingIfNeeded: bits >> shift) }
            self.init(
                uuid: (
                    0, 0, 0, 0, 0, 0, 0, isNegative ? 1 : 0,
                    byte(56), byte(48), byte(40), byte(32), byte(24), byte(16), byte(8), byte(0)
                )
            )
        }
    }
#endif
