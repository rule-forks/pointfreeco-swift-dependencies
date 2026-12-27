import IssueReporting

extension CachedValues {
    struct Reading: Sendable {
        let testIdentifier: TestContext.Testing.Test.ID?
    }
}
