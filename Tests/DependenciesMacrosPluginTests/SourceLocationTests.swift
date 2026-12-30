import SwiftSyntax
import SwiftSyntaxMacros
import Testing

@testable import DependenciesMacrosPlugin

@Suite
struct SourceLocationTests {
    @Test(arguments: [
        (#"C:\fleet\Tests\Client.swift"#, #""C:/fleet/Tests/Client.swift""#),
        ("/fleet/Tests/Client.swift", #""/fleet/Tests/Client.swift""#),
    ])
    func `the directive's file is a plain literal`(path: String, literal: String) {
        let location = AbstractSourceLocation(SourceLocation(line: 1, column: 1, offset: 0, file: path))
        #expect(location.directiveFile.description == literal)
    }
}
