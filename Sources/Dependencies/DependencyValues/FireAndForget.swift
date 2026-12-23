import ConcurrencyExtras
import IssueReporting

extension DependencyValues {
    public var fireAndForget: FireAndForget {
        self[FireAndForgetKey.self]
    }
}

public struct FireAndForget: Sendable {
    public let operation: @Sendable (String?, TaskPriority?, @Sendable @escaping () async throws -> Void) async -> Void
}

private enum FireAndForgetKey: DependencyKey {
}

extension FireAndForget {

    public func callAsFunction(
        name: String? = nil,
        priority: TaskPriority? = nil,
        @_inheritActorContext _ operation: @Sendable @escaping () async throws -> Void
    ) async {
        await self.operation(name, priority) { try await operation() }
    }
}

private final class FireAndForgetTasks: Sendable {
    // SAFETY: a lock, not an actor, so the operation's task starts from the caller's own task,
    // with its task locals, before `start` returns. It owns both fields.
    private let running = LockIsolated((next: 0, tasks: [Int: Task<Void, any Swift.Error>]()))
}

extension FireAndForgetTasks {
    func start(
        name: String?,
        priority: TaskPriority?,
        operation: @Sendable @escaping () async throws -> Void
    ) {
        self.running.withValue { running in
            let id = running.next
            running.next &+= 1
            running.tasks[id] = Task(name: name, priority: priority) {
                defer { self.running.withValue { $0.tasks[id] = nil } }
                try await operation()
            }
        }
    }
}

private let fireAndForgetTasks = FireAndForgetTasks()

extension FireAndForgetKey {
    public static let liveValue = FireAndForget { name, priority, operation in
        fireAndForgetTasks.start(name: name, priority: priority, operation: operation)
    }
    public static let testValue = FireAndForget { name, priority, operation in
        #if compiler(>=6.2)
            await Task(name: name, priority: priority) {
                await withErrorReporting { try await operation() }
            }
            .value
        #else
            await Task(priority: priority) {
                await withErrorReporting { try await operation() }
            }
            .value
        #endif
    }
}
