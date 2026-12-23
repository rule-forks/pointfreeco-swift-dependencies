import SwiftDiagnostics
public import SwiftSyntax
import SwiftSyntaxBuilder
public import SwiftSyntaxMacros

public enum DependencyEntryMainActorIsolationCheckMacro {}

extension DependencyEntryMainActorIsolationCheckMacro: DeclarationMacro {
    public static func expansion(
        of node: some FreestandingMacroExpansionSyntax,
        in context: some MacroExpansionContext
    ) throws -> [DeclSyntax] {
        context.diagnose(
            Diagnostic(
                node: node,
                message: MacroExpansionErrorMessage(
                    "entry must be 'nonisolated var' when default isolation is '@MainActor'"
                )
            )
        )
        return []
    }
}
