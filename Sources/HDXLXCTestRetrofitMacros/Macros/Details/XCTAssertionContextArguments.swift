import SwiftCompilerPlugin
import SwiftSyntax
import SwiftSyntaxBuilder
import SwiftSyntaxMacros

// MARK: XCTAssertionContextArguments

public struct XCTAssertionContextArguments {

  public var messageExpression: ExprSyntax?
  public var fileExpression: ExprSyntax?
  public var lineExpression: ExprSyntax?
  public var sourceLocationExpression: ExprSyntax?
  public var callSite: XCTAssertionCallSite

  package init(
    messageExpression: ExprSyntax?,
    fileExpression: ExprSyntax?,
    lineExpression: ExprSyntax?,
    sourceLocationExpression: ExprSyntax?,
    callSite: XCTAssertionCallSite = .magicLiterals
  ) {
    self.messageExpression = messageExpression
    self.fileExpression = fileExpression
    self.lineExpression = lineExpression
    self.sourceLocationExpression = sourceLocationExpression
    self.callSite = callSite
  }

}

// MARK: - Rewritten Arguments

extension XCTAssertionContextArguments {

  /// The message, in a form Swift Testing accepts where it expects a `Comment`.
  ///
  /// The declarations accept any `String` expression as the message, but only string literals
  /// (including interpolated ones) convert to `Comment`; anything else is wrapped in an
  /// interpolation. Swift Testing's comment parameters are autoclosures, so the message is
  /// still evaluated only when the assertion fails.
  package var commentExpression: ExprSyntax? {
    guard let messageExpression else {
      return nil
    }

    if messageExpression.is(StringLiteralExprSyntax.self) {
      return messageExpression
    }

    return "\"\\(\(messageExpression.trimmed))\""
  }

  /// The value for a `sourceLocation:` argument, if the caller supplied any location.
  ///
  /// An explicit `sourceLocation:` is forwarded as-is. XCTest-style `file:` and `line:` are
  /// converted at runtime by `SourceLocation.__xctRetrofit(file:line:callerFileID:)` (in the
  /// `HDXLXCTestRetrofit` library); a missing `file:` or `line:` falls back to the call site,
  /// matching the `#filePath`/`#line` defaults in the declarations. When the caller supplied
  /// neither, this is `nil` and Swift Testing attributes the issue to the expansion's own
  /// location: the call site.
  package var sourceLocationArgumentExpression: ExprSyntax? {
    if let sourceLocationExpression {
      return sourceLocationExpression
    }

    guard fileExpression != nil || lineExpression != nil else {
      return nil
    }

    let file = fileExpression ?? callSite.filePathExpression
    let line = lineExpression ?? callSite.lineExpression
    return """
      Testing.SourceLocation.__xctRetrofit(file: \(file.trimmed), line: \(line.trimmed), \
      callerFileID: \(callSite.fileIDExpression))
      """
  }

}

// MARK: - SwiftSyntax Interop

extension XCTAssertionContextArguments {

  package init?(
    labeledExprListSyntax: LabeledExprListSyntax,
    mandatoryArgumentCount: Int,
    callSite: XCTAssertionCallSite = .magicLiterals
  ) {
    guard labeledExprListSyntax.count >= mandatoryArgumentCount else {
      return nil
    }

    self.init(
      messageExpression: labeledExprListSyntax[labeledExprListSyntax.index(labeledExprListSyntax.startIndex, offsetBy: mandatoryArgumentCount)...].firstExpressionIfUnlabeled,
      fileExpression: labeledExprListSyntax.firstExpression(withLabel: "file"),
      lineExpression: labeledExprListSyntax.firstExpression(withLabel: "line"),
      sourceLocationExpression: labeledExprListSyntax.lastExpression(withLabel: "sourceLocation"),
      callSite: callSite
    )
  }
}

// MARK: - XCTAssertionCallSite

/// Where a macro was used, as expressions that evaluate to the call site's `#fileID`,
/// `#filePath` and `#line`.
public struct XCTAssertionCallSite {

  public var fileIDExpression: ExprSyntax
  public var filePathExpression: ExprSyntax
  public var lineExpression: ExprSyntax

  package init(
    fileIDExpression: ExprSyntax,
    filePathExpression: ExprSyntax,
    lineExpression: ExprSyntax
  ) {
    self.fileIDExpression = fileIDExpression
    self.filePathExpression = filePathExpression
    self.lineExpression = lineExpression
  }

  /// Magic literals, for when the compiler can't report the node's location (for example, when
  /// the macro call was itself produced by another macro).
  package static var magicLiterals: XCTAssertionCallSite {
    XCTAssertionCallSite(
      fileIDExpression: "#fileID",
      filePathExpression: "#filePath",
      lineExpression: "#line"
    )
  }

  /// The location of `node` as reported by `context`, or `magicLiterals` if it can't say.
  package init(
    of node: some FreestandingMacroExpansionSyntax,
    in context: some MacroExpansionContext
  ) {
    guard
      let fileIDLocation = context.location(of: node, at: .afterLeadingTrivia, filePathMode: .fileID),
      let filePathLocation = context.location(of: node, at: .afterLeadingTrivia, filePathMode: .filePath)
    else {
      self = .magicLiterals
      return
    }

    self.init(
      fileIDExpression: fileIDLocation.file,
      filePathExpression: filePathLocation.file,
      lineExpression: fileIDLocation.line
    )
  }

}
