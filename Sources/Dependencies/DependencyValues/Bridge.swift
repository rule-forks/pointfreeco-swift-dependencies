import Clock_Dependency
import Dependency

@available(iOS 16, macOS 13, tvOS 16, watchOS 9, *)
extension DependencyValues {
    public var continuousClock: any _Concurrency::Clock<Duration> {
        get { self[ContinuousKey.self] }
        set {
            self[ContinuousKey.self] = newValue
            if !DependencyValues.isPreparing { storage.continuous = bridged(newValue) }
        }
    }

    public var suspendingClock: any _Concurrency::Clock<Duration> {
        get { self[SuspendingKey.self] }
        set {
            self[SuspendingKey.self] = newValue
            if !DependencyValues.isPreparing { storage.suspending = bridged(newValue) }
        }
    }
}

@available(iOS 16, macOS 13, tvOS 16, watchOS 9, *)
extension DependencyValues {
    fileprivate enum ContinuousKey: DependencyKey {}

    fileprivate enum SuspendingKey: DependencyKey {}
}

@available(iOS 16, macOS 13, tvOS 16, watchOS 9, *)
extension DependencyValues.ContinuousKey {
    static var liveValue: any _Concurrency::Clock<Duration> { Lowered.value(.live) { $0.continuous } }

    static var previewValue: any _Concurrency::Clock<Duration> { Lowered.value(.preview) { $0.continuous } }

    static var testValue: any _Concurrency::Clock<Duration> { Lowered.value(.test) { $0.continuous } }
}

@available(iOS 16, macOS 13, tvOS 16, watchOS 9, *)
extension DependencyValues.SuspendingKey {
    static var liveValue: any _Concurrency::Clock<Duration> { Lowered.value(.live) { $0.suspending } }

    static var previewValue: any _Concurrency::Clock<Duration> { Lowered.value(.preview) { $0.suspending } }

    static var testValue: any _Concurrency::Clock<Duration> { Lowered.value(.test) { $0.suspending } }
}

@available(iOS 16, macOS 13, tvOS 16, watchOS 9, *)
private func bridged(_ clock: some _Concurrency::Clock<Duration>) -> any Clock.`Protocol`<Duration> {
    Bridge(clock)
}

@available(iOS 16, macOS 13, tvOS 16, watchOS 9, *)
private struct Bridge<Base: _Concurrency::Clock & Sendable>: Clock.`Protocol` where Base.Duration == Duration {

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
