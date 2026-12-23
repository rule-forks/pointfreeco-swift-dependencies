#if Clocks
    import Clock_Dependency
    import Clocks
    import Dependency

    @available(iOS 16, macOS 13, tvOS 16, watchOS 9, *)
    extension DependencyValues {
        public var continuousClock: any _Concurrency::Clock<Duration> {
            get { self[ContinuousClockKey.self] }
            set {
                self[ContinuousClockKey.self] = newValue
                if !DependencyValues.isPreparing { storage.continuous = bridged(newValue) }
            }
        }

        public var suspendingClock: any _Concurrency::Clock<Duration> {
            get { self[SuspendingClockKey.self] }
            set {
                self[SuspendingClockKey.self] = newValue
                if !DependencyValues.isPreparing { storage.suspending = bridged(newValue) }
            }
        }
    }

    @available(iOS 16, macOS 13, tvOS 16, watchOS 9, *)
    extension DependencyValues {
        fileprivate enum ContinuousClockKey: DependencyKey {}

        fileprivate enum SuspendingClockKey: DependencyKey {}
    }

    @available(iOS 16, macOS 13, tvOS 16, watchOS 9, *)
    extension DependencyValues.ContinuousClockKey {
        static var liveValue: any _Concurrency::Clock<Duration> { Lowered.value(.live) { $0.continuous } }

        static var testValue: any _Concurrency::Clock<Duration> { UnimplementedClock(.continuous) }
    }

    @available(iOS 16, macOS 13, tvOS 16, watchOS 9, *)
    extension DependencyValues.SuspendingClockKey {
        static var liveValue: any _Concurrency::Clock<Duration> { Lowered.value(.live) { $0.suspending } }

        static var testValue: any _Concurrency::Clock<Duration> { UnimplementedClock(.suspending) }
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
#endif
