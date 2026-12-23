import Dependency
import Random_Dependency

extension DependencyValues {
    public var withRandomNumberGenerator: WithRandomNumberGenerator {
        get { WithRandomNumberGenerator(shared: self[RandomKey.self]) }
        set {
            self[RandomKey.self] = newValue.shared
            if !DependencyValues.isPreparing { storage.random = newValue.shared }
        }
    }

    fileprivate enum RandomKey: DependencyKey {}
}

extension DependencyValues.RandomKey {
    static var liveValue: Random.Shared { Lowered.value(.live) { $0.random } }

    static var previewValue: Random.Shared { Lowered.value(.preview) { $0.random } }

    static var testValue: Random.Shared { Lowered.value(.test) { $0.random } }
}

public struct WithRandomNumberGenerator: Sendable {
    fileprivate let shared: Random.Shared

    fileprivate init(shared: Random.Shared) {
        self.shared = shared
    }

    public init(_ generator: some RandomNumberGenerator & Sendable) {
        self.shared = Random.Shared(Adapter(generator))
    }
}

extension WithRandomNumberGenerator {

    public func callAsFunction<R: Sendable>(
        _ work: @Sendable (inout any RandomNumberGenerator & Sendable) throws -> R
    ) rethrows -> R {
        var generator: any RandomNumberGenerator & Sendable = Bridge(shared)
        return try work(&generator)
    }
}

extension WithRandomNumberGenerator {

    fileprivate struct Bridge: RandomNumberGenerator, Sendable {
        let shared: Random.Shared

        init(_ shared: Random.Shared) {
            self.shared = shared
        }
    }

    fileprivate struct Adapter: Random.Generator, Sendable {
        var base: any RandomNumberGenerator & Sendable

        init(_ base: some RandomNumberGenerator & Sendable) {
            self.base = base
        }
    }
}

extension WithRandomNumberGenerator.Bridge {
    mutating func next() -> UInt64 {
        var bytes = [UInt8](repeating: 0, count: 8)
        var typed = bytes.mutableSpan
        var span = typed.mutableBytes
        do throws(Random.Error) {
            try shared.fill(&span)
        } catch {
            return 0
        }
        return bytes.enumerated().reduce(0) { $0 | UInt64($1.element) << (8 * UInt64($1.offset)) }
    }
}

extension WithRandomNumberGenerator.Adapter {
    mutating func fill(_ bytes: inout MutableRawSpan) throws(Random.Error) {
        var offset = 0
        while offset < bytes.byteCount {
            var word = base.next()
            for _ in 0..<min(8, bytes.byteCount - offset) {
                bytes.storeBytes(of: UInt8(truncatingIfNeeded: word), toByteOffset: offset, as: UInt8.self)
                word >>= 8
                offset += 1
            }
        }
    }
}
