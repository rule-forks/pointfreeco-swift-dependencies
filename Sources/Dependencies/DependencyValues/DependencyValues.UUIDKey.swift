public import IETF_RFC_4122_Dependency

#if Foundation
    public import Foundation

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

extension DependencyValues {
    public var uuid: IETF.RFC.`4122`.UUID.Generator {
        get { self[UUIDKey.self] }
        set {
            self[UUIDKey.self] = newValue
            if !DependencyValues.isPreparing { storage.uuid = newValue }
        }
    }

    fileprivate enum UUIDKey: DependencyKey {}
}

extension DependencyValues.UUIDKey {
    static var liveValue: IETF.RFC.`4122`.UUID.Generator { Lowered.value(.live) { $0.uuid } }

    static var previewValue: IETF.RFC.`4122`.UUID.Generator { Lowered.value(.preview) { $0.uuid } }

    static var testValue: IETF.RFC.`4122`.UUID.Generator { Lowered.value(.test) { $0.uuid } }
}
