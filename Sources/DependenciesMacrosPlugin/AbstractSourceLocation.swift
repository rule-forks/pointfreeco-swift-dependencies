import SwiftSyntax
import SwiftSyntaxMacros

extension AbstractSourceLocation {
    var directiveFile: ExprSyntax {
        guard
            let literal = self.file.as(StringLiteralExprSyntax.self),
            literal.openingPounds != nil,
            let path = literal.representedLiteralValue
        else {
            return self.file
        }
        return ExprSyntax(StringLiteralExprSyntax(content: path.replacing("\\", with: "/")))
    }
}
