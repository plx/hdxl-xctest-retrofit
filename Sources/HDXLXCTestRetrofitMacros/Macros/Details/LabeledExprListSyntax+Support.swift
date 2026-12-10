import SwiftCompilerPlugin
import SwiftSyntax
import SwiftSyntaxBuilder
import SwiftSyntaxMacros

extension LabeledExprListSyntax {

  /// Arguments for a Swift Testing call: `leadingArguments`, then the message (as a comment,
  /// unless `includeMessage` is `false`), then `sourceLocation:` if the caller supplied one.
  init(
    leadingArguments: [LabeledExprSyntax],
    contextArguments: XCTAssertionContextArguments,
    includeMessage: Bool = true
  ) {
    self = LabeledExprListSyntax {
      for leadingArgument in leadingArguments {
        leadingArgument
      }
      if includeMessage, let commentExpression = contextArguments.commentExpression {
        LabeledExprSyntax(expression: commentExpression)
      }
      if let sourceLocationExpression = contextArguments.sourceLocationArgumentExpression {
        LabeledExprSyntax(
          label: "sourceLocation",
          expression: sourceLocationExpression
        )
      }
    }
  }

  init(
    contextArguments: XCTAssertionContextArguments
  ) {
    self.init(
      leadingArguments: [],
      contextArguments: contextArguments
    )
  }

  init(
    assertionExpression: ExprSyntax,
    contextArguments: XCTAssertionContextArguments
  ) {
    self.init(
      leadingArguments: [LabeledExprSyntax(expression: assertionExpression)],
      contextArguments: contextArguments
    )
  }

  init(
    initialArgument: LabeledExprSyntax,
    contextArguments: XCTAssertionContextArguments,
    includeMessage: Bool = true
  ) {
    self.init(
      leadingArguments: [initialArgument],
      contextArguments: contextArguments,
      includeMessage: includeMessage
    )
  }

}
