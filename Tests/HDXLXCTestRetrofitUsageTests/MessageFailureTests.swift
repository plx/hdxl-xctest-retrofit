import Testing
import HDXLXCTestRetrofit

// Failures must carry the caller's message, however it was written. Each `withKnownIssue` block
// holds a single failing assertion, and its `matching:` closure checks the recorded comment.

private let expectedMessage = "a message held in a variable"

private func hasComment(_ issue: Issue, containing text: String) -> Bool {
  issue.comments.contains { $0.rawValue.contains(text) }
}

private func describe(_ value: Int) -> String {
  "value is \(value)"
}

@Suite
struct MessageFailureTests {

  let message = expectedMessage
  let sourceLocation: SourceLocation = #_sourceLocation

  enum TestError: Error {
    case expectedError
  }

  func functionThatThrows() throws -> Int {
    throw TestError.expectedError
  }

  func functionThatDoesNotThrow() throws -> Int {
    42
  }

  @Test("XCTAssert (failure) with a message variable")
  func xctAssert() {
    withKnownIssue {
      #XCTAssert(false, message)
    } matching: { issue in
      hasComment(issue, containing: expectedMessage)
    }
  }

  @Test("XCTAssertTrue (failure) with a message from a function call")
  func xctAssertTrue() {
    withKnownIssue {
      #XCTAssertTrue(false, describe(7))
    } matching: { issue in
      hasComment(issue, containing: "value is 7")
    }
  }

  @Test("XCTUnwrap (failure) with a message variable")
  func xctUnwrap() {
    withKnownIssue {
      _ = try? #XCTUnwrap(nil as Int?, message)
    } matching: { issue in
      hasComment(issue, containing: expectedMessage)
    }
  }

  @Test("XCTAssertEqual (failure) with a message variable")
  func xctAssertEqual() {
    withKnownIssue {
      #XCTAssertEqual(1, 2, message)
    } matching: { issue in
      hasComment(issue, containing: expectedMessage)
    }
  }

  @Test("XCTAssertEqual (failure) with a message variable and source location")
  func xctAssertEqualWithSourceLocation() {
    withKnownIssue {
      #XCTAssertEqual(1, 2, message, sourceLocation: sourceLocation)
    } matching: { issue in
      hasComment(issue, containing: expectedMessage)
        && issue.sourceLocation?.line == sourceLocation.line
    }
  }

  @Test("XCTAssertEqual with accuracy (failure) with a message variable")
  func xctAssertEqualWithAccuracy() {
    withKnownIssue {
      #XCTAssertEqual(1.0, 2.0, accuracy: 0.1, message)
    } matching: { issue in
      hasComment(issue, containing: expectedMessage)
    }
  }

  @Test("XCTFail with a message variable")
  func xctFail() {
    withKnownIssue {
      #XCTFail(message)
    } matching: { issue in
      hasComment(issue, containing: expectedMessage)
    }
  }

  @Test("XCTAssertThrowsError (failure) with a message variable")
  func xctAssertThrowsError() {
    withKnownIssue {
      #XCTAssertThrowsError(try functionThatDoesNotThrow(), message)
    } matching: { issue in
      hasComment(issue, containing: expectedMessage)
    }
  }

  @Test("XCTAssertNoThrow (failure) with a message variable")
  func xctAssertNoThrow() {
    withKnownIssue {
      #XCTAssertNoThrow(try functionThatThrows(), message)
    } matching: { issue in
      hasComment(issue, containing: expectedMessage)
    }
  }

  @Test("XCTAssertNoThrow (failure) message can mention the caller's own `error`")
  func xctAssertNoThrowMessageNamedError() {
    // The expansion catches the thrown error; it must not capture this `error` variable.
    let error = "the caller's error"
    withKnownIssue {
      #XCTAssertNoThrow(try functionThatThrows(), "context: \(error)")
    } matching: { issue in
      hasComment(issue, containing: "context: the caller's error")
    }
  }
}
