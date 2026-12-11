# Review instructions: public macro declarations and DocC

These checks add to the root `REVIEW.md` for changes under `Sources/HDXLXCTestRetrofit/`: the
two declaration files (`RetrofitMacros.swift`, `RetrofitMacrosWithSourceLocation.swift`), the
runtime helper the expansions call (`SourceLocation+XCTRetrofit.swift`), and the DocC catalog
(`HDXLXCTestRetrofit.docc/`). This target is the package's entire public surface: everything here
is what users type and read.

The runtime helper is public only because expansions are compiled in client modules. Keep it
underscored and hidden from documentation, and keep it free of preconditions or traps: it runs
inside users' tests, and `SourceLocation` itself traps on a line below 1.

## Severity here

🔴 Important, in addition to the root list:

- A change to an existing declaration that makes previously valid call sites fail to compile or
  resolve to a different overload, unless the PR calls it out as an intentional breaking change.
- A new overload that makes existing call sites ambiguous.
- A `file:`/`line:` declaration that stops accepting a call XCTest's own assertion of the same
  name accepts (see "XCTest fidelity").
- An `#externalMacro(module:type:)` whose `module` is not `"HDXLXCTestRetrofitMacros"` or whose
  `type` string does not exactly match a concrete macro type in that module. The compiler only
  reports this when some client actually uses that overload.

🟡 Nit at most: doc-comment wording, declaration order, `MARK` comments, article prose.

## Always check

### XCTest fidelity (`RetrofitMacros.swift`)

The promise to users is that prefixing an XCTest assertion with `#` keeps it compiling. Compare
each declaration with XCTest's assertion of the same name:

- same base name, argument labels and parameter order, including the position of `accuracy:`
  and the trailing `errorHandler` closure;
- `@autoclosure` expression and message parameters where XCTest has them, with the same
  `throws` behavior;
- `file: StaticString = #filePath` and `line: UInt = #line`, with the same types and defaults;
- generic constraints no stricter than XCTest's (`Equatable`, `Comparable`, `FloatingPoint` and
  `Numeric` for the `accuracy:` overloads, `AnyObject?` for identity).

Additions XCTest does not have (for example `#XCTAssertThrowsError` returning the thrown error
under `@discardableResult`) are fine as long as they cannot break a call that compiles with
XCTest. The doc comment should mention them.

### The two declaration files stay in sync

Every declaration in `RetrofitMacros.swift` needs a counterpart in
`RetrofitMacrosWithSourceLocation.swift` that is identical except that `file:` and `line:` are
replaced by a single `sourceLocation: SourceLocation` in the same position. Everything else
matches: name, generic parameters and constraints, the other parameters and their defaults,
return type, `@discardableResult`, and the `#externalMacro` type. Flag a PR that adds or changes
one side only.

`sourceLocation` has no default value on purpose. With a default, a call that passes neither
`file:`/`line:` nor `sourceLocation:` would match both overloads and be ambiguous. Adding a
default there is Important.

### Doc comments describe the real expansion

- Every parameter is documented, no stale parameters remain, and stated defaults match the
  signature.
- A `- Returns:` section appears only when the declaration returns a value, and describes what
  the expansion actually produces.
- Claims about throwing, rethrowing, returning the expression's value, or when an issue is
  recorded must match the implementation in
  `Sources/HDXLXCTestRetrofitMacros/Macros/Concrete/`. When flagging a mismatch, cite the
  implementation line.
- Summary lines follow the house pattern: "Emulation of `XCTFoo`", and for the
  `sourceLocation:` variants the suffix ", but accepting a `Testing.SourceLocation` parameter
  instead of a `file` and `line` pair."

### DocC catalog (`HDXLXCTestRetrofit.docc/`)

- A new public macro is curated in a topic group on the landing page `HDXLXCTestRetrofit.md`;
  a removed or renamed one is removed from it.
- Overloads that share a name (`XCTAssertEqual`, `XCTAssertNotEqual` and their `accuracy:`
  forms) are linked with a disambiguation suffix such as `-v2e5`. Changing one of those
  signatures can invalidate the suffix, so check that links to changed overloads still resolve
  (`just docs generate-documentation <dir>` reports unresolved links).
- Code samples in the articles (`GettingStarted.md`, `MigratingFromXCTest.md`,
  `MigratingValidationFunctions.md`) are what users copy. They must compile against the
  declared signatures and describe behavior the expansion actually has.
- Do not add `REVIEW.md` or any other non-article Markdown inside the `.docc` catalog: DocC
  treats every Markdown file there as documentation.
