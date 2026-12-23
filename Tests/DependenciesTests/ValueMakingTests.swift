import Dependencies
import Foundation
import IssueReporting
import Synchronization
import Testing

@Suite struct ValueMakingTests {
    @Test func `a live value reads another dependency`() {
        withDependencies {
            $0.context = .live
        } operation: {
            @Dependency(Middle.self) var middle
            #expect(middle.path == ["middle", "inner"])
        }
    }

    @Test func `live values read each other three deep`() {
        withDependencies {
            $0.context = .live
        } operation: {
            @Dependency(Outer.self) var outer
            #expect(outer.path == ["outer", "middle", "inner"])
        }
    }

    @Test func `two reads at once make the value once`() {
        let made = Mutex([Int]())
        onThreads(2) { index in
            // The second read starts once the first one is making the value.
            if index == 1 { Shared.started.wait() }
            withDependencies {
                $0.context = .live
            } operation: {
                if index == 1 { Shared.proceed.signal() }
                @Dependency(Shared.self) var shared
                let number = shared.number
                made.withLock { $0.append(number) }
            }
        }
        #expect(made.withLock { $0 } == [1, 1])
        #expect(Shared.count.withLock { $0 } == 1)
    }

    @Test func `a prepare after a read reports its issue`() {
        withDependencies {
            $0.context = .live
        } operation: {
            @Dependency(Read.self) var read
            #expect(read.number == 0)
            #if DEBUG
                withKnownIssue {
                    prepareDependencies { $0[Read.self] = Read(number: 1) }
                } matching: {
                    $0.description.contains("has already been accessed or prepared")
                }
            #else
                prepareDependencies { $0[Read.self] = Read(number: 1) }
            #endif
            #expect(read.number == 0)
        }
    }

    @Test func `a prepare during a read reports its issue`() {
        let reporter = Reporter()
        let numbers = Mutex([Int]())
        onThreads(2) { index in
            if index == 1 { Slow.started.wait() }
            withIssueReporters([reporter]) {
                withDependencies {
                    $0.context = .live
                } operation: {
                    if index == 1 {
                        prepareDependencies { $0[Slow.self] = Slow(number: 1) }
                        Slow.proceed.signal()
                    }
                    @Dependency(Slow.self) var slow
                    let number = slow.number
                    numbers.withLock { $0.append(number) }
                }
            }
        }
        #if DEBUG
            let messages = reporter.messages.withLock { $0 }
            #expect(messages.count == 1)
            #expect(messages.first?.contains("has already been accessed or prepared") == true)
        #endif
        #expect(numbers.withLock { $0 } == [0, 0])
    }

    @Test func `a default may prepare its own dependency`() {
        withDependencies {
            $0.context = .live
        } operation: {
            @Dependency(Own.self) var own
            #expect(own.number == 0)
            #expect(own.number == 1)
        }
    }

    @Test func `a replaced value may read a dependency when it ends`() {
        withDependencies {
            $0.context = .live
        } operation: {
            prepareDependencies {
                $0[Ending.self] = Ending(object: Reading())
                $0[Ending.self] = Ending(object: nil)
            }
            @Dependency(Ending.self) var ending
            #expect(ending.object == nil)
            #expect(Reading.ended.withLock { $0 } == ["inner"])
        }
    }
}

private func onThreads(_ count: Int, _ operation: @escaping @Sendable (Int) -> Void) {
    let group = DispatchGroup()
    for index in 0..<count {
        group.enter()
        Thread {
            operation(index)
            group.leave()
        }.start()
    }
    group.wait()
}

private struct Inner: DependencyKey {
    var path: [String]
    static var liveValue: Inner { Inner(path: ["inner"]) }
    static var testValue: Inner { liveValue }
}

private struct Middle: DependencyKey {
    var path: [String]
    static var liveValue: Middle {
        @Dependency(Inner.self) var inner
        return Middle(path: ["middle"] + inner.path)
    }
    static var testValue: Middle { liveValue }
}

private struct Outer: DependencyKey {
    var path: [String]
    static var liveValue: Outer {
        @Dependency(Middle.self) var middle
        return Outer(path: ["outer"] + middle.path)
    }
    static var testValue: Outer { liveValue }
}

private struct Shared: DependencyKey {
    var number: Int
    static let count = Mutex(0)
    static let started = DispatchSemaphore(value: 0)
    static let proceed = DispatchSemaphore(value: 0)
    static var liveValue: Shared {
        let number = count.withLock {
            $0 += 1
            return $0
        }
        started.signal()
        proceed.wait()
        return Shared(number: number)
    }
    static var testValue: Shared { liveValue }
}

private struct Slow: DependencyKey {
    var number: Int
    static let started = DispatchSemaphore(value: 0)
    static let proceed = DispatchSemaphore(value: 0)
    static var liveValue: Slow {
        started.signal()
        proceed.wait()
        return Slow(number: 0)
    }
    static var testValue: Slow { liveValue }
}

private struct Read: DependencyKey {
    var number: Int
    static var liveValue: Read { Read(number: 0) }
    static var testValue: Read { liveValue }
}

private struct Own: DependencyKey {
    var number: Int
    static var liveValue: Own {
        prepareDependencies { $0[Own.self] = Own(number: 1) }
        return Own(number: 0)
    }
    static var testValue: Own { liveValue }
}

private struct Ending: DependencyKey {
    var object: Reading?
    static var liveValue: Ending { Ending(object: nil) }
    static var testValue: Ending { liveValue }
}

private final class Reading: Sendable {
    static let ended = Mutex([String]())

    deinit {
        @Dependency(Inner.self) var inner
        let path = inner.path
        Reading.ended.withLock { $0 += path }
    }
}

private final class Reporter: IssueReporter {
    let messages = Mutex([String]())

    func reportIssue(
        _ message: @autoclosure () -> String?,
        severity: IssueSeverity,
        fileID: StaticString,
        filePath: StaticString,
        line: UInt,
        column: UInt
    ) {
        let message = message() ?? ""
        messages.withLock { $0.append(message) }
    }
}
