import Dependencies
import DependenciesTestSupport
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

    @Test func `values made apart keep defaults of their own`() {
        @Dependency(Kept.self) var here
        let apart = DependencyValues()
        let kept = apart[Kept.self]
        #expect(kept !== here)
        withDependencies {
            $0 = apart
        } operation: {
            @Dependency(Kept.self) var inside
            #expect(inside === kept)
            #expect(here !== kept)
        }
        #expect(apart[Kept.self] === kept)
    }

    @Test func `a default is kept for each context`() {
        @Dependency(Kept.self) var kept
        let test = kept
        let live = withDependencies {
            $0.context = .live
        } operation: {
            kept
        }
        #expect(live !== test)
        #expect(kept === test)
    }

    @Test func `the issue of a default names the read that made it, once`() {
        let reporter = Reporter()
        withIssueReporters([reporter]) {
            @Dependency(Reporting.self) var reporting; let line = #line
            #expect(reporting.number == 0)
            #expect(reporting.number == 0)
            #expect(reporter.lines.withLock { $0 } == [UInt(line)])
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

@Suite(.dependency(Scoped(name: "suite")))
struct ValuesOfATestInAScopeTests {
    @Test(arguments: [false, true]) func `a test inside the scope of its suite keeps defaults of its own`(first: Bool) {
        @Dependency(Scoped.self) var scoped
        @Dependency(Owned.self) var owned
        #expect(scoped.name == "suite")
        #expect(owned.test == Test.current?.id)
    }

    @Test func `another test inside that scope keeps its own`() {
        @Dependency(Owned.self) var owned
        #expect(owned.test == Test.current?.id)
    }
}

private struct Scoped: DependencyKey {
    var name: String
    static var liveValue: Scoped { Scoped(name: "live") }
    static var testValue: Scoped { Scoped(name: "test") }
}

private struct Owned: DependencyKey {
    var test: Test.ID?
    static var liveValue: Owned { Owned(test: Test.current?.id) }
    static var testValue: Owned { liveValue }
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

private final class Kept: DependencyKey, Sendable {
    static var liveValue: Kept { Kept() }
    static var testValue: Kept { Kept() }
}

private struct Reporting: TestDependencyKey {
    var number: Int
    static var testValue: Reporting {
        reportIssue("made")
        return Reporting(number: 0)
    }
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
    let lines = Mutex([UInt]())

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
        lines.withLock { $0.append(line) }
    }
}
