# Plan: Unit tests for the FileStorage protocol

## Context

- Protocol under test: `FileStorage` in `Sources/FileStorage/FileStorage.swift`
  - `func load(_ url: URL) throws -> Data` (sync, throwing)
  - `func save(_ data: Data, _ url: URL) async throws -> Void` (async, throwing)
- Test double: `FileStorageMock` (same file) with `loadClosure` / `saveClosure`.
- Dependency wiring: `FileStorageKey: TestDependencyKey` (`testValue = getMock()`)
  and `DependencyValues.fileStorage` accessor.
- Testing approach per the swift-dependencies "Testing" docs
  (https://swiftpackageindex.com/pointfreeco/swift-dependencies/1.17.2/documentation/dependencies/testing):
  Swift Testing traits via the `DependenciesTestSupport` library, e.g.
  `@Test(.dependency(\.fileStorage, mock))`.

## Decisions (agreed with Michael)

1. Tests for URL/data forwarding (the closures merely receive the arguments the
   protocol already defines) are NOT necessary — dropped.
2. The mock's `try!` calls are a mistake and will be fixed (option A) so that
   throwing closures propagate errors instead of trapping. Error-propagation
   tests are included.
3. `DependenciesTestSupport` is added to the **test target only**, never to
   app/library targets (per the docs' warning).
4. The dependency wiring itself (e.g. that `FileStorageKey.testValue` resolves
   correctly) is accepted as correct per swift-dependencies and is not tested.

## Changes

### 1. `Sources/FileStorage/FileStorage.swift` — fix the mock

- `load`: `return try! loadClosure(url)` → `return try loadClosure(url)`
- `save`: `return try! await saveClosure(data, url)` → `return try await saveClosure(data, url)`

No other source changes.

### 2. `Package.swift` — test target dependency

- Add `.product(name: "DependenciesTestSupport", package: "swift-dependencies")`
  to the `FileStorageTests` test target's `dependencies` array.
  (Only the test target; the library target keeps just `Dependencies`.)

### 3. `Tests/FileStorageTests/FileStorageTests.swift` — the tests

Replace the placeholder `example()` test with a suite. Each test builds a
`FileStorageMock` with the closures it needs and attaches it via the
`.dependency(\.fileStorage, ...)` test trait.

A small private `TestError: Error` is defined for the throwing cases.

Tests:

| # | Test | What it proves |
|---|------|----------------|
| 1 | `loadReturnsDataFromClosure` | `loadClosure`'s returned `Data` comes back out of `fileStorage.load(url)` through the dependency. |
| 2 | `loadPropagatesError` | A `loadClosure` that throws surfaces that error to the caller (`#expect(throws:)`). |
| 3 | `saveAcceptsDataWithoutError` | `saveClosure` runs for the given data/url; `save` completes without throwing. |
| 4 | `savePropagatesError` | A `saveClosure` that throws surfaces that error (`#expect(throws:)` around the async call). |

Notes:

- Success-path closures capture nothing beyond what they must; forwarding
  assertions are intentionally omitted per decision 1.
- The throwing closures use a dedicated `TestError` so the assertion can pin
  the exact error rather than "any error".
- Tests stay parallel-safe: each test supplies its own mock instance via the
  trait, so there is no shared state between tests.

## Verification

Run via MobileBuildMCP (step 4 of the task):

    mobilebuildmcp swift-package test --package-path . --test-product FileStorageTests

All 4 tests must pass; the placeholder `example()` test is removed.

## Out of scope

- No changes to the protocol itself, `FileStorageKey`, or `DependencyValues`.
- No live (disk-backed) implementation is introduced — this library currently
  only defines the protocol and mock.