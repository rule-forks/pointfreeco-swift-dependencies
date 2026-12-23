import IssueReporting

public protocol AssertionFailureEffect: Sendable {
    func callAsFunction(
        _ message: @autoclosure () -> String,
        file: StaticString,
        line: UInt
    )
}

extension AssertionFailureEffect {
    @_disfavoredOverload
    @_transparent
    public func callAsFunction(
        _ message: @autoclosure () -> String = "",
        file: StaticString = #file,
        line: UInt = #line
    ) {
        self.callAsFunction(message(), file: file, line: line)
    }
}
