import SwiftDiagnostics
import SwiftOperators
import SwiftParser
public import SwiftSyntax
import SwiftSyntaxBuilder
public import SwiftSyntaxMacros

#if !canImport(SwiftSyntax600)
    import SwiftSyntaxMacroExpansion
#endif

public struct DependencyEndpointIgnoredMacro: AccessorMacro {}

extension DependencyEndpointIgnoredMacro {
    public static func expansion<
        Context: MacroExpansionContext,
        Declaration: DeclSyntaxProtocol
    >(
        of node: AttributeSyntax,
        providingAccessorsOf declaration: Declaration,
        in context: Context
    ) throws -> [AccessorDeclSyntax] {
        return []
    }
}
