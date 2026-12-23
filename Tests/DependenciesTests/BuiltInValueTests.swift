import Dependencies
import Foundation
import IssueReporting
import Testing

@Suite struct BuiltInValueTests {
    @Test func `uuid gives a Foundation UUID`() {
        let id: UUID = withDependencies {
            $0.uuid = UUIDGenerator { UUID(7) }
        } operation: {
            @Dependency(\.uuid) var uuid
            return uuid()
        }
        #expect(id == UUID(7))
    }

    #if DEBUG
        @Test func `a value without an override reports an issue in a test`() {
            func reports(_ name: String, _ read: () -> Void) {
                withKnownIssue {
                    read()
                } matching: { issue in
                    issue.description.contains(#"@Dependency(\.\#(name)) has no test implementation"#)
                }
            }
            reports("date") {
                @Dependency(\.date) var date
                _ = date
            }
            reports("uuid") {
                @Dependency(\.uuid) var uuid
                _ = uuid
            }
            reports("locale") {
                @Dependency(\.locale) var locale
                _ = locale
            }
            reports("preferredLocales") {
                @Dependency(\.preferredLocales) var preferredLocales
                _ = preferredLocales
            }
            reports("withRandomNumberGenerator") {
                @Dependency(\.withRandomNumberGenerator) var withRandomNumberGenerator
                _ = withRandomNumberGenerator
            }
        }

        @Test func `a clock without an override reports an issue in a test`() async {
            await withKnownIssue {
                @Dependency(\.continuousClock) var clock
                try await clock.sleep(for: .zero)
            }
            await withKnownIssue {
                @Dependency(\.suspendingClock) var clock
                try await clock.sleep(for: .zero)
            }
        }
    #endif

    @Test func `the live locale is the autoupdating one`() {
        withDependencies {
            $0.context = .live
        } operation: {
            @Dependency(\.locale) var locale
            #expect(locale == .autoupdatingCurrent)
        }
    }
}
