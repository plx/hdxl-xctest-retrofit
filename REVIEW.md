# Review instructions

This package ships freestanding expression macros (`#XCTAssertEqual(...)` and friends) whose
expansions are Swift Testing code (`#expect`, `#require`, `Issue.record`) compiled inside
*other people's* test suites. It is heading for a 1.0.0 release, after which the public macro
declarations are a semver-stable API. `CLAUDE.md` describes the architecture; this file only
says what to flag and how seriously.

Subdirectory files add checks on top of this one:

- `Sources/HDXLXCTestRetrofit/REVIEW.md`: public macro declarations and the DocC catalog.
- `Sources/HDXLXCTestRetrofitMacros/REVIEW.md`: macro implementations (expansion logic).

Checks for `Tests/` live in this file, because a `REVIEW.md` under a directory named `Tests` is
not read.

## What Important means here

Reserve 🔴 Important for findings that would ship a broken or wrong assertion to users, or stop
the package from building or resolving for them:

- An expansion that fails to compile for a call the public declarations accept (wrong
  initializer or label, misplaced `try`/`await`, missing parentheses, type mismatch).
- An expansion that compiles but changes the assertion's meaning: it passes where XCTest would
  fail or the reverse, evaluates a user expression zero times or more than once, drops the
  custom message, or attributes the failure to the wrong source location.
- A source-breaking change to a public macro declaration (name, argument labels, parameter
  order, generic constraints, return type, `@discardableResult`, default values) that the PR
  does not call out as intentional.
- A declaration whose `#externalMacro(module:type:)` names a type that does not exist or is not
  registered in `Sources/HDXLXCTestRetrofitMacros/Plugin.swift`.
- A change that breaks the build on a supported toolchain (Swift 6.0 / Xcode 16.0 and later),
  or that narrows the `swift-syntax` version range in `Package.swift`.
- A new or changed expansion with no usage test that compiles and runs it (see "Tests" below).
- A test change that leaves a failure path unable to detect the failure it was written for.

Everything else (naming, style, refactoring, comment and doc wording, test organization) is
🟡 Nit at most. Use 🟣 Pre-existing for real bugs in code the PR touches but did not introduce.

## Cap the nits

Report at most five Nits per review. Prefer Nits about user-facing text (doc comments, DocC
articles, README) over Nits about internal code.

## Do not report

- Individual formatting or lint issues that `swift-format` (`.swift-format`) or SwiftLint
  (`.swiftlint.yml`, `.swiftlint_tests.yml`) would catch. If a diff is plainly unformatted, one
  Nit suggesting `just format all` is enough.
- `Package.resolved` churn, and anything under `.build/`, `.swiftpm/` or `.vscode/`.
- The repeated per-macro boilerplate in the two declaration files: Swift has no way to share a
  macro declaration or its doc comment, so the duplication is deliberate.
- XCTest usage in `Tests/HDXLXCTestRetrofitTests/` or `Sources/HDXLXCTestRetrofitClient/`.
  `assertMacroExpansion` (from `SwiftSyntaxMacrosTestSupport`) is XCTest-based, so do not
  suggest moving those tests to Swift Testing.
- The `__macro_local_…` names in expected expansions: `makeUniqueName` output is deterministic
  in `assertMacroExpansion`, so these strings are not brittle.
- Unsupported XCTest features listed under "Known Limitations" in `CLAUDE.md` (expectations,
  skipping, expected failures, and so on). Their absence is not a finding.
- The minimum platform versions in `Package.swift`: Swift Testing requires them.
- The contents of `Sources/HDXLXCTestRetrofitClient/`. It is a scratch executable for manual
  checks; report only changes that break `swift build` or that make another target depend on it.

## Always check

### A macro change is wired through every layer

Adding, renaming or removing a macro (or one of its overloads) touches all of these. Flag any
that are missing:

1. Declaration in `Sources/HDXLXCTestRetrofit/RetrofitMacros.swift`.
2. Matching `sourceLocation:` declaration in
   `Sources/HDXLXCTestRetrofit/RetrofitMacrosWithSourceLocation.swift`.
3. Concrete type in `Sources/HDXLXCTestRetrofitMacros/Macros/Concrete/`.
4. Registration in `Sources/HDXLXCTestRetrofitMacros/Plugin.swift`.
5. Usage tests in `Tests/HDXLXCTestRetrofitUsageTests/`: success and failure, each with and
   without `sourceLocation:`.
6. Expansion tests in `Tests/HDXLXCTestRetrofitTests/MacroExpansionTests.swift`.
7. A topic entry in `Sources/HDXLXCTestRetrofit/HDXLXCTestRetrofit.docc/HDXLXCTestRetrofit.md`
   and the "Supported Assertions" list in `README.md`.

Items 1 to 5 are Important when missing; items 6 and 7 are Nits.

### Tests

- Expansion tests compare text only; they never type-check the expanded code. Any change that
  produces a new *shape* of generated code (a new argument combination, wrapper, initializer
  call or closure) needs a usage test that compiles and runs that shape. A call that passes
  `file:` and `line:` explicitly is a different shape from one that relies on their defaults,
  because declared defaults never reach the macro implementation.
- Treat an edit to an expected-expansion string as a behavior change. Check that the new text
  is correct Swift that keeps the assertion's meaning, rather than accepting it because the test
  now passes.
- In `*FailureTests.swift`, `withKnownIssue` passes as soon as one issue is recorded, so a block
  holding several assertions stays green even if all but one of them stop failing. In new or
  modified failure tests, flag blocks with more than one assertion that is meant to fail
  (Nit). Do not report this pattern in tests the PR does not touch.
- New tests of source-location forwarding should check where the issue was attributed (for
  example with `withKnownIssue`'s `matching:` closure comparing `issue.sourceLocation`), not
  only that some issue was recorded (Nit).
- Removing a failure test, marking it `.disabled`, or switching it to `isIntermittent: true` is
  Important unless the PR explains why.
- Keep the `#if canImport(HDXLXCTestRetrofitMacros)` guards in the expansion tests; they keep
  cross-compiled test runs building.

### Toolchain and dependency compatibility

CI (`.github/workflows/swift.yml`) builds with a single Xcode version, so review is the main
guard for older toolchains.

- Language features and standard-library, Swift Testing or `swift-syntax` APIs newer than what
  Swift 6.0 / Xcode 16.0 ships must be behind a conditional-compilation check, and every branch
  must compile on every supported toolchain.
- A guard that asks whether the toolchain has an API or feature should use
  `#if compiler(>=X)`; `#if swift(>=X)` tracks the language mode instead (Nit).
- In `#if`/`#else` pairs, check that each branch declares the same names with the same meaning.
  Getting this wrong has broken older toolchains in this repository before.
- `swift-syntax` is a dependency of every client that uses these macros, and clients often
  depend on other macro packages too. Narrowing its version range causes dependency-resolution
  failures downstream (Important). Widening it is welcome but the code must build against every
  major version the new range admits.
- Changes to `swift-tools-version`, `platforms`, `products` or `swiftLanguageModes` in
  `Package.swift` affect every client: the PR should say so, and `README.md` ("Requirements")
  and `CLAUDE.md` should match.
- A new dependency for the `HDXLXCTestRetrofit` library or macro target is inherited by every
  client: flag it unless the PR justifies it.

### Evidence

- A claim about what an expansion does needs a `file:line` citation to the code that builds it,
  or to an expansion test that shows it. Do not infer behavior from a macro's name or doc
  comment: in this package docs and implementation have drifted apart before.
- A claim about XCTest or Swift Testing semantics should name the API it relies on (for example
  `withKnownIssue`, `#expect(throws:)`, `Issue.record`).

### Tooling and CI

- `just` recipes (`justfile`, `commands/*.just`): a recipe's name and comment should match the
  commands it runs, and aggregate recipes should list the variants their names promise (Nit).
- `.github/workflows/swift.yml` must keep running `swift build` and `swift test` for pull
  requests to `main`. Removing either is Important. If the toolchain matrix changes, the "CI/CD"
  section of `CLAUDE.md` and the README requirements should change with it (Nit).
