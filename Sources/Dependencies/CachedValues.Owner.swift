import IssueReporting

extension CachedValues {
    struct Owner: Hashable {
        private let test: TestContext.Testing.Test.ID?
        private let hash: Int

        init(_ test: TestContext.Testing.Test.ID?) {
            self.test = test
            self.hash = test?.hashValue ?? 0
        }
    }
}

extension CachedValues.Owner {
    static func == (lhs: Self, rhs: Self) -> Bool {
        lhs.hash == rhs.hash && lhs.test == rhs.test
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(hash)
    }
}
