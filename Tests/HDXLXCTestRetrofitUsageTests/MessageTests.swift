import Testing
import HDXLXCTestRetrofit

// The declarations accept any `String` expression as the message, not just a literal. Swift
// Testing's comment parameters are typed `Comment`, which only literals convert to implicitly,
// so these tests make sure non-literal messages still compile once expanded.

private func describe(_ value: Int) -> String {
  "value is \(value)"
}

@Suite
struct MessageTests {

  let message = "a message held in a variable"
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

  @Test("Unary assertions with non-literal messages")
  func unaryAssertions() throws {
    #XCTAssert(true, message)
    #XCTAssertTrue(true, describe(1))
    #XCTAssertFalse(false, message + "!")
    #XCTAssertNil(nil as Int?, message, sourceLocation: sourceLocation)
    #XCTAssertNotNil(1 as Int?, describe(1), file: #filePath, line: #line)
    let unwrapped = try #XCTUnwrap(1 as Int?, message)
    #expect(unwrapped == 1)
  }

  @Test("Binary assertions with non-literal messages")
  func binaryAssertions() {
    #XCTAssertEqual(1, 1, message)
    #XCTAssertNotEqual(1, 2, describe(2), sourceLocation: sourceLocation)
    #XCTAssertIdentical(nil, nil, message)
    #XCTAssertLessThanOrEqual(1, 1, message)
  }

  @Test("Tolerance assertions with non-literal messages")
  func toleranceAssertions() {
    #XCTAssertEqual(1.0, 1.05, accuracy: 0.1, message)
    #XCTAssertNotEqual(1.0, 2.0, accuracy: 0.1, describe(3), sourceLocation: sourceLocation)
  }

  @Test("Throwing assertions with non-literal messages")
  func throwingAssertions() {
    #XCTAssertThrowsError(try functionThatThrows(), message)
    #XCTAssertThrowsError(try functionThatThrows(), describe(4)) { error in
      #expect(error is TestError)
    }
    #XCTAssertNoThrow(try functionThatDoesNotThrow(), message)
  }
}
