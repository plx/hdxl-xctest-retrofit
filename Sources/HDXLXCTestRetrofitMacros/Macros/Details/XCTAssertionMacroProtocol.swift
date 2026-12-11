import SwiftCompilerPlugin
import SwiftSyntax
import SwiftSyntaxBuilder
import SwiftSyntaxMacros

// MARK: XCTAssertionMacroProtocol

#if swift(>=6.2)
public protocol _XCTAssertionMacroProtocol: SendableMetatype { }
#else
public protocol _XCTAssertionMacroProtocol { }
#endif

public protocol XCTAssertionMacroProtocol: ExpressionMacro, _XCTAssertionMacroProtocol {
  
  static var mandatoryArgumentCount: Int { get }
  static var rewrittenInvocationName: String { get }

  static func expectedInvocationFunctionName() throws -> String

}

// MARK: - Default Implementations

extension XCTAssertionMacroProtocol {
  
  public static var rewrittenInvocationName: String { "expect"}
  
  public static func expectedInvocationFunctionName() throws -> String {
    // `XCTAssertEqualMacro` -> `XCTAssertEqual`; standard-library only, so the
    // plugin doesn't need Foundation (which isn't implicitly visible off Apple platforms).
    let typeName = String(describing: self)
    let prefix = "XCT"
    let suffix = "Macro"
    guard
      typeName.hasPrefix(prefix),
      typeName.hasSuffix(suffix)
    else {
      throw XCTAssertionMacroError.unableToInferXCTAssertionName(String(reflecting: self))
    }
    return String(typeName.dropLast(suffix.count))
  }
  
}

// MARK: - Convenience API

extension XCTAssertionMacroProtocol {
  
  package static func verifyInvocationName(of node: some FreestandingMacroExpansionSyntax) throws {
    let expectedName = try expectedInvocationFunctionName()
    let observedName = node.macroName.trimmed.text
    guard observedName == expectedName else {
      throw XCTAssertionMacroError.unexpectedXCTAssertionName(expectedName, observedName)
    }
  }
  
  package static func verifyArgumentCount(of node: some FreestandingMacroExpansionSyntax) throws {
    guard node.arguments.count >= mandatoryArgumentCount else {
      throw XCTAssertionMacroError.insufficientArgumentCount(
        String(reflecting: self),
        mandatoryArgumentCount,
        node.arguments.count
      )
    }
  }
  
  package static func verifyStandardProperties(of node: some FreestandingMacroExpansionSyntax) throws {
    try verifyInvocationName(of: node)
    try verifyArgumentCount(of: node)
  }

  package static func extractContextArguments(
    of node: some FreestandingMacroExpansionSyntax,
    in context: some MacroExpansionContext
  ) throws -> XCTAssertionContextArguments {
    guard
      let contextArguments = XCTAssertionContextArguments(
        labeledExprListSyntax: node.arguments,
        mandatoryArgumentCount: mandatoryArgumentCount,
        callSite: XCTAssertionCallSite(of: node, in: context)
      )
    else {
      throw XCTAssertionMacroError.unableToExtractContextArguments(String(reflecting: self))
    }
    
    return contextArguments
  }
  
}

