import SwiftCompilerPlugin
import SwiftSyntax
import SwiftSyntaxBuilder
import SwiftSyntaxMacros

public enum XCTAssertNoThrowMacro: XCTAssertionMacroProtocol {

  public static let mandatoryArgumentCount: Int = 1

  public static func expansion(
    of node: some FreestandingMacroExpansionSyntax,
    in context: some MacroExpansionContext
  ) throws -> ExprSyntax {
    try verifyStandardProperties(of: node)
    let contextArguments = try extractContextArguments(of: node, in: context)

    guard let expression = node.arguments.first?.expression else {
      throw XCTAssertionMacroError.unableToExtractContextArguments(String(reflecting: self))
    }

    // A unique name, so a message that mentions the caller's own `error` still means theirs.
    let caughtError = context.makeUniqueName("error")

    // The message is interpolated into the issue's comment, so any `String` expression works.
    let issueComment: ExprSyntax
    if let messageExpression = contextArguments.messageExpression {
      issueComment = "\"Unexpected error thrown: \\(\(caughtError)) - \\(\(messageExpression.trimmed))\""
    } else {
      issueComment = "\"Unexpected error thrown: \\(\(caughtError))\""
    }

    let issueRecordArguments = LabeledExprListSyntax(
      initialArgument: LabeledExprSyntax(expression: issueComment),
      contextArguments: contextArguments,
      includeMessage: false
    )

    // XCTest callers write `#XCTAssertNoThrow(try foo())`; adding a second `try` in front of
    // theirs would warn "no calls to throwing functions occur within 'try' expression".
    let evaluation: ExprSyntax
    if let tryExpression = expression.as(TryExprSyntax.self),
       tryExpression.questionOrExclamationMark == nil {
      evaluation = expression.trimmed
    } else {
      evaluation = "try \(expression.conditionallyWrappedInParentheses(shouldWrap: true))"
    }

    // Evaluate the expression, recording an issue (and carrying on) if it throws.
    return
      """
      {
        do {
          _ = \(evaluation)
        } catch let \(caughtError) {
          Issue.record(\(issueRecordArguments))
        }
      }()
      """
  }

}
