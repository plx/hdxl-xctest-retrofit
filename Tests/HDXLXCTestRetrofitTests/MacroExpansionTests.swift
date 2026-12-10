import SwiftSyntax
import SwiftSyntaxBuilder
import SwiftSyntaxMacros
import SwiftSyntaxMacrosTestSupport
import XCTest
import HDXLXCTestRetrofitMacros

// Macro implementations build for the host, so the corresponding module is not available when cross-compiling. Cross-compiled tests may still make use of the macro itself in end-to-end tests.
#if canImport(HDXLXCTestRetrofitMacros)

private func allTestMacros() -> [String: XCTAssertionMacroProtocol.Type] {
  [
    "XCTFail": XCTFailMacro.self,
    "XCTUnwrap": XCTUnwrapMacro.self,
    "XCTAssert": XCTAssertMacro.self,
    "XCTAssertTrue": XCTAssertTrueMacro.self,
    "XCTAssertFalse": XCTAssertFalseMacro.self,
    "XCTAssertNotNil": XCTAssertNotNilMacro.self,
    "XCTAssertNil": XCTAssertNilMacro.self,
    "XCTAssertEqual": XCTAssertEqualMacro.self,
    "XCTAssertNotEqual": XCTAssertNotEqualMacro.self,
    "XCTAssertIdentical": XCTAssertIdenticalMacro.self,
    "XCTAssertNotIdentical": XCTAssertNotIdenticalMacro.self,
    "XCTAssertGreaterThan": XCTAssertGreaterThanMacro.self,
    "XCTAssertGreaterThanOrEqual": XCTAssertGreaterThanOrEqualMacro.self,
    "XCTAssertLessThan": XCTAssertLessThanMacro.self,
    "XCTAssertLessThanOrEqual": XCTAssertLessThanOrEqualMacro.self,
    "XCTAssertThrowsError": XCTAssertThrowsErrorMacro.self,
    "XCTAssertNoThrow": XCTAssertNoThrowMacro.self
  ]
}

#if swift(>=6.1)
let testMacros: [String: XCTAssertionMacroProtocol.Type] = allTestMacros()
#else
nonisolated(unsafe) let testMacros: [String: XCTAssertionMacroProtocol.Type] = allTestMacros()
#endif
#endif

final class MacroExpansionTests: XCTestCase {
  
  
func testXCTAssertExpansion() throws {
#if canImport(HDXLXCTestRetrofitMacros)
    assertTrimmedMacroExpansion(
      """
      #XCTAssert(true)
      """,
      expandedSource:
      """
      #expect(Bool((true)))
      """,
      macros: testMacros
    )
    
    assertTrimmedMacroExpansion(
      """
      #XCTAssert(true, "boo!")
      """,
      expandedSource:
      """
      #expect(Bool((true)), "boo!")
      """,
      macros: testMacros
    )
    
    assertTrimmedMacroExpansion(
      """
      #XCTAssert(true, "boo!", file: file, line: line)
      """,
      expandedSource:
      """
      #expect(Bool((true)), "boo!", sourceLocation: Testing.SourceLocation.__xctRetrofit(file: file, line: line, callerFileID: "TestModule/test.swift"))
      """,
      macros: testMacros
    )

    assertTrimmedMacroExpansion(
      """
      #XCTAssert(true, message)
      """,
      expandedSource:
      """
      #expect(Bool((true)), "\\(message)")
      """,
      macros: testMacros
    )
#endif
  }

  func testXCTUnwrapExpansion() throws {
#if canImport(HDXLXCTestRetrofitMacros)
    assertTrimmedMacroExpansion(
      """
      #XCTUnwrap(value, describe(value), line: line)
      """,
      expandedSource:
      """
      #require((value), "\\(describe(value))", sourceLocation: Testing.SourceLocation.__xctRetrofit(file: "test.swift", line: line, callerFileID: "TestModule/test.swift"))
      """,
      macros: testMacros
    )
#endif
  }

  func testXCTFailExpansion() throws {
#if canImport(HDXLXCTestRetrofitMacros)
    assertTrimmedMacroExpansion(
      """
      #XCTFail()
      """,
      expandedSource:
      """
      Issue.record()
      """,
      macros: testMacros
    )

    assertTrimmedMacroExpansion(
      """
      #XCTFail("boo!")
      """,
      expandedSource:
      """
      Issue.record("boo!")
      """,
      macros: testMacros
    )

    assertTrimmedMacroExpansion(
      """
      #XCTFail(message, file: file, line: line)
      """,
      expandedSource:
      """
      Issue.record("\\(message)", sourceLocation: Testing.SourceLocation.__xctRetrofit(file: file, line: line, callerFileID: "TestModule/test.swift"))
      """,
      macros: testMacros
    )

    assertTrimmedMacroExpansion(
      """
      #XCTFail("boo!", sourceLocation: location)
      """,
      expandedSource:
      """
      Issue.record("boo!", sourceLocation: location)
      """,
      macros: testMacros
    )
#endif
  }
  
  func testXCTAssertEqualExpansion() throws {
#if canImport(HDXLXCTestRetrofitMacros)
    assertTrimmedMacroExpansion(
      """
      #XCTAssertEqual(a, b)
      """,
      expandedSource:
      """
      #expect((a) == (b))
      """,
      macros: testMacros
    )
    
    assertTrimmedMacroExpansion(
      """
      #XCTAssertEqual(a, b, "boo!")
      """,
      expandedSource:
      """
      #expect((a) == (b), "boo!")
      """,
      macros: testMacros
    )
    
    assertTrimmedMacroExpansion(
      """
      #XCTAssertEqual(a, b, "boo!", file: file, line: line)
      """,
      expandedSource:
      """
      #expect((a) == (b), "boo!", sourceLocation: Testing.SourceLocation.__xctRetrofit(file: file, line: line, callerFileID: "TestModule/test.swift"))
      """,
      macros: testMacros
    )

    // A missing `file:` or `line:` comes from the call site, like XCTest's defaults.
    assertTrimmedMacroExpansion(
      """
      #XCTAssertEqual(a, b, file: file)
      """,
      expandedSource:
      """
      #expect((a) == (b), sourceLocation: Testing.SourceLocation.__xctRetrofit(file: file, line: 1, callerFileID: "TestModule/test.swift"))
      """,
      macros: testMacros
    )

    assertTrimmedMacroExpansion(
      """
      #XCTAssertEqual(a, b, line: line)
      """,
      expandedSource:
      """
      #expect((a) == (b), sourceLocation: Testing.SourceLocation.__xctRetrofit(file: "test.swift", line: line, callerFileID: "TestModule/test.swift"))
      """,
      macros: testMacros
    )

    // A `sourceLocation:` argument is forwarded unchanged.
    assertTrimmedMacroExpansion(
      """
      #XCTAssertEqual(a, b, "boo!", sourceLocation: location)
      """,
      expandedSource:
      """
      #expect((a) == (b), "boo!", sourceLocation: location)
      """,
      macros: testMacros
    )

    // Only string literals convert to `Comment`, so other messages are interpolated.
    assertTrimmedMacroExpansion(
      """
      #XCTAssertEqual(a, b, message)
      """,
      expandedSource:
      """
      #expect((a) == (b), "\\(message)")
      """,
      macros: testMacros
    )

    assertTrimmedMacroExpansion(
      """
      #XCTAssertEqual(a, b, "value: \\(a)")
      """,
      expandedSource:
      """
      #expect((a) == (b), "value: \\(a)")
      """,
      macros: testMacros
    )
#endif
  }
  
  func testXCTAssertNoThrowExpansion() throws {
#if canImport(HDXLXCTestRetrofitMacros)
    assertTrimmedMacroExpansion(
      """
      #XCTAssertNoThrow(nonThrowingFunction())
      """,
      expandedSource:
      """
      {
        do {
          _ = try (nonThrowingFunction())
        } catch let __macro_local_5errorfMu_ {
          Issue.record("Unexpected error thrown: \\(__macro_local_5errorfMu_)")
        }
      }()
      """,
      macros: testMacros
    )

    // The caller's own `try` is kept, and no second `try` is added in front of it.
    assertTrimmedMacroExpansion(
      """
      #XCTAssertNoThrow(try throwingFunction())
      """,
      expandedSource:
      """
      {
        do {
          _ = try throwingFunction()
        } catch let __macro_local_5errorfMu_ {
          Issue.record("Unexpected error thrown: \\(__macro_local_5errorfMu_)")
        }
      }()
      """,
      macros: testMacros
    )

    // The caught error has a unique name, so a message can mention the caller's own `error`.
    assertTrimmedMacroExpansion(
      """
      #XCTAssertNoThrow(nonThrowingFunction(), "context: \\(error)")
      """,
      expandedSource:
      """
      {
        do {
          _ = try (nonThrowingFunction())
        } catch let __macro_local_5errorfMu_ {
          Issue.record("Unexpected error thrown: \\(__macro_local_5errorfMu_) - \\("context: \\(error)")")
        }
      }()
      """,
      macros: testMacros
    )

    assertTrimmedMacroExpansion(
      """
      #XCTAssertNoThrow(nonThrowingFunction(), "Should not throw", file: file, line: line)
      """,
      expandedSource:
      """
      {
        do {
          _ = try (nonThrowingFunction())
        } catch let __macro_local_5errorfMu_ {
          Issue.record("Unexpected error thrown: \\(__macro_local_5errorfMu_) - \\("Should not throw")", sourceLocation: Testing.SourceLocation.__xctRetrofit(file: file, line: line, callerFileID: "TestModule/test.swift"))
        }
      }()
      """,
      macros: testMacros
    )

    assertTrimmedMacroExpansion(
      """
      #XCTAssertNoThrow(try throwingFunction(), message, sourceLocation: location)
      """,
      expandedSource:
      """
      {
        do {
          _ = try throwingFunction()
        } catch let __macro_local_5errorfMu_ {
          Issue.record("Unexpected error thrown: \\(__macro_local_5errorfMu_) - \\(message)", sourceLocation: location)
        }
      }()
      """,
      macros: testMacros
    )
#endif
  }

  func testXCTAssertThrowsErrorExpansion() throws {
#if canImport(HDXLXCTestRetrofitMacros)
    assertTrimmedMacroExpansion(
      """
      #XCTAssertThrowsError(try throwingFunction())
      """,
      expandedSource:
      """
      {
        let __macro_local_11thrownErrorfMu_ = #expect(throws: (any Error).self) {
            (try throwingFunction())
        }

        return __macro_local_11thrownErrorfMu_
      }()
      """,
      macros: testMacros
    )
    
    assertTrimmedMacroExpansion(
      """
      #XCTAssertThrowsError(try throwingFunction(), "Expected to throw")
      """,
      expandedSource:
      """
      {
        let __macro_local_11thrownErrorfMu_ = #expect(throws: (any Error).self, "Expected to throw") {
            (try throwingFunction())
        }

        return __macro_local_11thrownErrorfMu_
      }()
      """,
      macros: testMacros
    )
    
    assertTrimmedMacroExpansion(
      """
      #XCTAssertThrowsError(try throwingFunction(), "Expected to throw", file: file, line: line)
      """,
      expandedSource:
      """
      {
        let __macro_local_11thrownErrorfMu_ = #expect(throws: (any Error).self, "Expected to throw", sourceLocation: Testing.SourceLocation.__xctRetrofit(file: file, line: line, callerFileID: "TestModule/test.swift")) {
            (try throwingFunction())
        }

        return __macro_local_11thrownErrorfMu_
      }()
      """,
      macros: testMacros
    )
    
    assertTrimmedMacroExpansion(
      """
      #XCTAssertThrowsError(try throwingFunction(), message)
      """,
      expandedSource:
      """
      {
        let __macro_local_11thrownErrorfMu_ = #expect(throws: (any Error).self, "\\(message)") {
            (try throwingFunction())
        }

        return __macro_local_11thrownErrorfMu_
      }()
      """,
      macros: testMacros
    )

    assertTrimmedMacroExpansion(
      """
      #XCTAssertThrowsError(try throwingFunction()) { error in
        print(error)
      }
      """,
      expandedSource:
      """
      {
        let __macro_local_11thrownErrorfMu_ = #expect(throws: (any Error).self) {
            (try throwingFunction())
        }
        if let __macro_local_11thrownErrorfMu_ {
          { error in
            print(error)
          }(__macro_local_11thrownErrorfMu_)
        }

        return __macro_local_11thrownErrorfMu_
      }()
      """,
      macros: testMacros
    )
    
    assertTrimmedMacroExpansion(
      """
      #XCTAssertThrowsError(try throwingFunction(), "custom message") { error in
        print(error)
      }
      """,
      expandedSource:
      """
      {
        let __macro_local_11thrownErrorfMu_ = #expect(throws: (any Error).self, "custom message") {
            (try throwingFunction())
        }
        if let __macro_local_11thrownErrorfMu_ {
          { error in
            print(error)
          }(__macro_local_11thrownErrorfMu_)
        }

        return __macro_local_11thrownErrorfMu_
      }()
      """,
      macros: testMacros
    )
#endif
  }
}


func assertTrimmedMacroExpansion(
  _ originalSource: String,
  expandedSource expectedExpandedSource: String,
  diagnostics: [DiagnosticSpec] = [],
  macros: [String: Macro.Type],
  applyFixIts: [String]? = nil,
  fixedSource expectedFixedSource: String? = nil,
  testModuleName: String = "TestModule",
  testFileName: String = "test.swift",
  indentationWidth: Trivia = .spaces(4),
  file: StaticString = #filePath,
  line: UInt = #line
) {
  assertMacroExpansion(
    originalSource.trimmingTrailingWhitespace(),
    expandedSource: expectedExpandedSource.trimmingTrailingWhitespace(),
    diagnostics: diagnostics,
    macros: macros,
    applyFixIts: applyFixIts,
    fixedSource: expectedFixedSource,
    testModuleName: testModuleName,
    testFileName: testFileName,
    indentationWidth: indentationWidth,
    file: file,
    line: line
  )
}
