import Testing
import HDXLXCTestRetrofit

// Failures reported through explicit `file:`/`line:` arguments must be attributed to that file
// and line (or, when only one of them is given, to the call site for the other), exactly as
// XCTest does. Each `withKnownIssue` block holds a single failing assertion, and its `matching:`
// closure checks where the issue was attributed.

private let helperFile: StaticString = "SomeModule/Helpers.swift"
private let helperFileName = "Helpers.swift"
private let helperLine: UInt = 123

private func isAttributed(_ issue: Issue, toFileNamed fileName: String, line: Int) -> Bool {
  issue.sourceLocation?.fileName == fileName && issue.sourceLocation?.line == line
}

private func isAttributedToHelper(_ issue: Issue) -> Bool {
  isAttributed(issue, toFileNamed: helperFileName, line: Int(helperLine))
}

/// A validation helper written the XCTest way: failures should point at its caller.
private func validateAnswer(
  _ value: Int,
  file: StaticString = #filePath,
  line: UInt = #line
) {
  #XCTAssertEqual(value, 42, "wrong answer", file: file, line: line)
}

@Suite
struct FileAndLineFailureTests {

  enum TestError: Error {
    case expectedError
  }

  func functionThatThrows() throws -> Int {
    throw TestError.expectedError
  }

  func functionThatDoesNotThrow() throws -> Int {
    42
  }

  @Test("Validation helper attributes failures to its caller")
  func validationHelper() {
    let expectedLine = #line + 2
    withKnownIssue {
      validateAnswer(41)
    } matching: { issue in
      issue.sourceLocation?.fileID == #fileID && issue.sourceLocation?.line == expectedLine
    }
  }

  @Test("XCTAssert (failure) with file and line")
  func xctAssert() {
    withKnownIssue {
      #XCTAssert(false, file: helperFile, line: helperLine)
    } matching: { issue in
      isAttributedToHelper(issue)
    }
  }

  @Test("XCTAssertNil (failure) with file and line")
  func xctAssertNil() {
    withKnownIssue {
      #XCTAssertNil(1 as Int?, "message", file: helperFile, line: helperLine)
    } matching: { issue in
      isAttributedToHelper(issue)
    }
  }

  @Test("XCTUnwrap (failure) with file and line")
  func xctUnwrap() {
    withKnownIssue {
      _ = try? #XCTUnwrap(nil as Int?, file: helperFile, line: helperLine)
    } matching: { issue in
      isAttributedToHelper(issue)
    }
  }

  @Test("XCTAssertEqual (failure) with file and line")
  func xctAssertEqual() {
    withKnownIssue {
      #XCTAssertEqual(1, 2, file: helperFile, line: helperLine)
    } matching: { issue in
      isAttributedToHelper(issue)
    }
  }

  @Test("XCTAssertEqual with accuracy (failure) with file and line")
  func xctAssertEqualWithAccuracy() {
    withKnownIssue {
      #XCTAssertEqual(1.0, 2.0, accuracy: 0.1, file: helperFile, line: helperLine)
    } matching: { issue in
      isAttributedToHelper(issue)
    }
  }

  @Test("XCTFail with file and line")
  func xctFail() {
    withKnownIssue {
      #XCTFail("failure", file: helperFile, line: helperLine)
    } matching: { issue in
      isAttributedToHelper(issue)
    }
  }

  @Test("XCTAssertThrowsError (failure) with file and line")
  func xctAssertThrowsError() {
    withKnownIssue {
      #XCTAssertThrowsError(try functionThatDoesNotThrow(), file: helperFile, line: helperLine)
    } matching: { issue in
      isAttributedToHelper(issue)
    }
  }

  @Test("XCTAssertNoThrow (failure) with file and line")
  func xctAssertNoThrow() {
    withKnownIssue {
      #XCTAssertNoThrow(try functionThatThrows(), file: helperFile, line: helperLine)
    } matching: { issue in
      isAttributedToHelper(issue)
    }
  }

  @Test("XCTAssertEqual (failure) with file only uses the call site's line")
  func fileOnly() {
    let expectedLine = #line + 2
    withKnownIssue {
      #XCTAssertEqual(1, 2, file: helperFile)
    } matching: { issue in
      isAttributed(issue, toFileNamed: helperFileName, line: expectedLine)
    }
  }

  @Test("XCTAssertEqual (failure) with line only uses the call site's file")
  func lineOnly() {
    withKnownIssue {
      #XCTAssertEqual(1, 2, line: helperLine)
    } matching: { issue in
      issue.sourceLocation?.fileID == #fileID && issue.sourceLocation?.line == Int(helperLine)
    }
  }
}
