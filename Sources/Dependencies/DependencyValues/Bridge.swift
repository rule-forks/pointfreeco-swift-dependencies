import Clock_Dependency
import Dependency

@available(iOS 16, macOS 13, tvOS 16, watchOS 9, *)
extension DependencyValues {
    public var continuousClock: any _Concurrency::Clock<Duration> {
        get { self[ContinuousKey.self] }
        set {
            self[ContinuousKey.self] = newValue
            if !DependencyValues.isPreparing { storage.continuousClock = bridged(newValue) }
        }
    }

    public var suspendingClock: any _Concurrency::Clock<Duration> {
        get { self[SuspendingKey.self] }
        set {
            self[SuspendingKey.self] = newValue
            if !DependencyValues.isPreparing { storage.suspendingClock = bridged(newValue) }
        }
    }
}

@available(iOS 16, macOS 13, tvOS 16, watchOS 9, *)
extension DependencyValues {
    private enum ContinuousKey: DependencyKey {
        static var liveValue: any _Concurrency::Clock<Duration> { Lowered.value(.live) { $0.continuousClock } }
        static var previewValue: any _Concurrency::Clock<Duration> { Lowered.value(.preview) { $0.continuousClock } }
        static var testValue: any _Concurrency::Clock<Duration> { Lowered.value(.test) { $0.continuousClock } }
    }

    private enum SuspendingKey: DependencyKey {
        static var liveValue: any _Concurrency::Clock<Duration> { Lowered.value(.live) { $0.suspendingClock } }
        static var previewValue: any _Concurrency::Clock<Duration> { Lowered.value(.preview) { $0.suspendingClock } }
        static var testValue: any _Concurrency::Clock<Duration> { Lowered.value(.test) { $0.suspendingClock } }
    }
}

@available(iOS 16, macOS 13, tvOS 16, watchOS 9, *)
private func bridged(_ clock: any _Concurrency::Clock<Duration>) -> any Clock.Nonsending<Duration> {
    func wrap<Base: _Concurrency::Clock & Sendable>(_ base: Base) -> any Clock.Nonsending<Duration>
    where Base.Duration == Duration {
        Bridge(base)
    }
    return wrap(clock)
}

@available(iOS 16, macOS 13, tvOS 16, watchOS 9, *)
private struct Bridge<Base: _Concurrency::Clock & Sendable>: Clock.Nonsending where Base.Duration == Duration {

    let base: Base

    init(_ base: Base) {
        self.base = base
    }
}

@available(iOS 16, macOS 13, tvOS 16, watchOS 9, *)
extension Bridge {
    typealias Instant = Base.Instant

    var now: Instant { base.now }

    var minimumResolution: Duration { base.minimumResolution }

    nonisolated(nonsending)
        func sleep(until deadline: Instant, tolerance: Duration?) async throws
    {
        try await base.sleep(until: deadline, tolerance: tolerance)
    }
}
