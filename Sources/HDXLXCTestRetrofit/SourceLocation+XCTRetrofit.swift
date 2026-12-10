import Testing

extension SourceLocation {

  /// Converts XCTest-style `file` and `line` arguments into a `SourceLocation`.
  ///
  /// The macros in this package expand to calls of this function when a caller passes `file:`
  /// and/or `line:` (as migrated validation helpers do). It is public only because those
  /// expansions are compiled in the caller's module; don't call it directly.
  ///
  /// - Parameters:
  ///   - file: The file to attribute the failure to: XCTest's `file` argument, usually
  ///     `#filePath` (or `#file` in older code).
  ///   - line: The line to attribute the failure to.
  ///   - callerFileID: The `#fileID` of the macro's call site. It supplies the module name,
  ///     which XCTest's `file` argument doesn't carry, and stands in for `file` if that is
  ///     empty.
  ///
  /// - Returns: A source location pointing at `file` and `line`.
  @_documentation(visibility: private)
  public static func __xctRetrofit(
    file: StaticString,
    line: UInt,
    callerFileID: String
  ) -> SourceLocation {
    let filePath = String(describing: file)
    let fileName = filePath.split { $0 == "/" || $0 == "\\" }.last
    let moduleName = callerFileID.split(separator: "/", maxSplits: 1).first

    let fileID: String
    if let moduleName, let fileName {
      fileID = "\(moduleName)/\(fileName)"
    } else {
      fileID = callerFileID
    }

    return SourceLocation(
      fileID: fileID,
      filePath: filePath.isEmpty ? fileID : filePath,
      line: max(1, Int(clamping: line)),
      column: 1
    )
  }

}
