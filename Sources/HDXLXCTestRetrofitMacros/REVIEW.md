# Review instructions: macro implementations

These checks add to the root `REVIEW.md` for changes under `Sources/HDXLXCTestRetrofitMacros/`.
This target is the compiler plugin. Its output is Swift source that is compiled inside users'
test suites, so a mistake here shows up as a compile error or a wrong test result in someone
else's code, often only for one combination of arguments.

## Severity here

🔴 Important: any check under "Expansion correctness" that fails for a call the public
declarations in `Sources/HDXLXCTestRetrofit/` accept. Show the call and the expansion it
produces.

🟡 Nit at most:

- refactoring the protocol hierarchy in `Macros/Details/`, including the repeated
  source-location branches in `LabeledExprListSyntax+Support.swift`;
- access levels (`public`, `package`) on types in this target. The macro target is not a
  library product, so its `public` types are not part of the package's API;
- the redundant `addDefensiveParentheses = true` overrides on some unary macros.

## Expansion correctness (always check)

Arguments are type-checked against the macro declaration before expansion, so reason about the
calls the declarations accept, not arbitrary syntax. For each changed expansion, trace every
accepted combination: with and without a message, with explicit `file:` and/or `line:`, with
`sourceLocation:`, and for `XCTAssertThrowsError` with a trailing closure, an argument closure,
or no closure.

- **What the implementation sees.** Only arguments written at the call site reach the macro.
  Declared defaults (`""`, `#filePath`, `#line`) never appear in `node.arguments`, so "no
  `file:` argument" and "explicit `file:` argument" are separate code paths and both need
  handling and a usage test.
- **Each user expression appears exactly once.** Duplicating an operand repeats its side
  effects and cost; dropping one loses the check. The message should be evaluated only when the
  assertion fails, as in XCTest. Swift Testing's comment parameters are autoclosures, so pass
  the message through rather than evaluating it up front.
- **Messages must type-check as `Comment`.** The declarations accept any `String` expression as
  the message (a variable, a function call, a literal). Swift Testing's `#expect`, `#require`
  and `Issue.record` take a `Comment`, which string literals and string interpolations convert
  to but a `String` value does not. Check that a non-literal message still compiles once
  expanded; this needs a usage test, since expansion tests only compare text.
- **Source locations.** `sourceLocation:` is forwarded as given. `file:`/`line:` (a `StaticString`
  and a `UInt`) go through the library's `SourceLocation.__xctRetrofit(file:line:callerFileID:)`,
  with a missing one filled in from the call site (`XCTAssertionCallSite`). All of this is built
  in `XCTAssertionContextArguments`; flag expansions that assemble these arguments themselves.
  A caller-supplied location that is silently dropped is Important: validation helpers rely on
  it to point failures at their callers.
- **Parenthesize spliced operands.** User expressions are spliced into operator expressions
  (`lhs == rhs`, `!expr`, `expr != nil`, `abs(lhs - rhs) <= accuracy`). Every spliced operand
  must be wrapped via `conditionallyWrappedInParentheses(shouldWrap:)`. Otherwise
  `#XCTAssertFalse(a || b)` or `#XCTAssertEqual(x ?? 0, y)` change meaning. Flag new splices
  without it, and any override that sets `addDefensiveParentheses` to `false`.
- **Thrown errors.** Users write `try` inside the argument (`#XCTAssertEqual(try f(), 1)`), as
  they would with XCTest. Except in `XCTAssertThrowsError` and `XCTAssertNoThrow`, an error
  thrown by a user expression propagates out of the expansion, so the enclosing test must be
  `throws`. XCTest instead records such an error as a failure. This is the intended design;
  flag changes that make some macros behave differently from the rest. An expansion that adds
  its own `try` should not cause "no calls to throwing functions occur within 'try'" warnings
  for expressions XCTest accepts silently (Nit).
- **`async`.** The declarations' autoclosures are not `async`, so `await` inside an argument is
  rejected before expansion, as it is in XCTest. If a PR makes them `async`, check every
  expansion with an `await` expression. The expansions wrapped in an immediately invoked closure
  (`{ ... }()`, used by `XCTAssertThrowsError` and `XCTAssertNoThrow`) become `async` closures
  whose call is not awaited, so they will not compile.
- **Hygiene.** Names the expansion declares (locals, closure parameters, `catch let error`) are
  in scope for any user expression spliced inside them. A user message mentioning their own
  `error` variable, for example, would silently bind to the caught error instead. Introduced
  names must come from `context.makeUniqueName(_:)`, or the user expression must sit outside
  that scope.
- **Fidelity to XCTest for edge cases.** Changes to the `accuracy:` expansions should be checked
  against XCTest's behavior for equal infinities (XCTest compares with `==` first, so they pass),
  NaN, negative accuracy, and the types the `Numeric` overload admits. Unsigned integers, for
  example, have no `abs` and trap on underflowing subtraction.

## Plugin mechanics (always check)

- **Name derivation.** `expectedInvocationFunctionName()` derives the macro name from the
  Swift type name (`XCTAssertEqualMacro` becomes `XCTAssertEqual`), and
  `verifyInvocationName(of:)` throws when the two disagree. A concrete type that is renamed or
  added without the `XCT<Name>Macro` shape must override `expectedInvocationFunctionName()`, as
  the `accuracy:` macros do. A rename must also update the `#externalMacro(type:)` strings in
  both declaration files and the list in `Plugin.swift`.
- **Diagnostics, not traps.** Malformed input must surface as a thrown `XCTAssertionMacroError`
  (which the compiler reports as a diagnostic), never as `fatalError`, a force unwrap, or an
  unguarded `precondition`. A trap crashes the plugin process for the user's whole build. The
  existing `precondition`s in the `extract…Components` helpers are safe only because
  `verifyArgumentCount(of:)` runs first, and new ones need the same guarantee.
- **`\(raw:)` interpolation** may splice only strings the macro owns (such as `operatorSymbol`),
  never user syntax. User expressions go in through ordinary `\(expr)` interpolation.
- Expansions built from string interpolation should be validated, for example with
  `validatedAndErasedToExprSyntax()`, so malformed output becomes a diagnostic at expansion
  time (Nit).
- Code here must compile against every `swift-syntax` version that `Package.swift` admits.
  Flag APIs that are newer than the lower bound or deprecated in the newest admitted version.
