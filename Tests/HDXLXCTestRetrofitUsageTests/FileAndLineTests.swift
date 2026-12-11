import Testing
import HDXLXCTestRetrofit

// These tests pass `file:` and/or `line:` explicitly, the way migrated validation helpers do.
// Those arguments take a different expansion path than calls relying on the declared defaults,
// so these tests exist to make sure that path compiles and passes.

@Suite
struct FileAndLineTests {

  let file: StaticString = #filePath
  let line: UInt = #line

  enum TestError: Error {
    case expectedError
  }

  func functionThatThrows() throws -> Int {
    throw TestError.expectedError
  }

  func functionThatDoesNotThrow() throws -> Int {
    42
  }

  @Test("Unary assertions with explicit file and line")
  func unaryAssertions() throws {
    #XCTAssert(true, file: file, line: line)
    #XCTAssertTrue(true, "message", file: file, line: line)
    #XCTAssertFalse(false, file: file)
    #XCTAssertNil(nil as Int?, line: line)
    #XCTAssertNotNil(1 as Int?, "message", file: file, line: line)
    let unwrapped = try #XCTUnwrap(1 as Int?, file: file, line: line)
    #expect(unwrapped == 1)
  }

  @Test("Binary assertions with explicit file and line")
  func binaryAssertions() {
    #XCTAssertEqual(1, 1, file: file, line: line)
    #XCTAssertNotEqual(1, 2, "message", file: file, line: line)
    #XCTAssertLessThan(1, 2, file: file)
    #XCTAssertGreaterThanOrEqual(2, 1, line: line)
  }

  @Test("Tolerance assertions with explicit file and line")
  func toleranceAssertions() {
    #XCTAssertEqual(1.0, 1.05, accuracy: 0.1, file: file, line: line)
    #XCTAssertNotEqual(1.0, 2.0, accuracy: 0.1, "message", file: file, line: line)
  }

  @Test("Throwing assertions with explicit file and line")
  func throwingAssertions() {
    #XCTAssertThrowsError(try functionThatThrows(), file: file, line: line)
    #XCTAssertThrowsError(try functionThatThrows(), "message", file: file, line: line) { error in
      #expect(error is TestError)
    }
    #XCTAssertNoThrow(try functionThatDoesNotThrow(), file: file, line: line)
    #XCTAssertNoThrow(try functionThatDoesNotThrow(), "message", line: line)
  }
}
