import SwiftDiagnostics
public import SwiftSyntax
import SwiftSyntaxBuilder
public import SwiftSyntaxMacros

public enum DependencyEntrySendableCheckMacro {}

extension DependencyEntrySendableCheckMacro: DeclarationMacro {
    public static func expansion(
        of node: some FreestandingMacroExpansionSyntax,
        in context: some MacroExpansionContext
    ) throws -> [DeclSyntax] {
        context.diagnose(
            Diagnostic(
                node: node,
                message: MacroExpansionErrorMessage(
                    "entry value must be 'Sendable'"
                )
            )
        )
        return []
    }
}
