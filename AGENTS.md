# AGENTS.md

Guidance for AI coding agents working in this repository.

## Project overview

ZenApplication is a library of reusable application components: persistent local file references,
list view models, property wrappers (`@ThreadSafe`, `@UserDefaultsStorage`), a base class for asynchronous
operations, version comparison, number formatting, common models and debugging tools.

- Distribution: **Swift Package Manager only** (CocoaPods support was dropped — do not add a podspec).
- Swift tools version: **6.4**, language mode: **Swift 6** (strict concurrency checking is on).
- Platforms: iOS 26+, tvOS 26+, macOS 26+, watchOS 26+.
- Product: a single **static** library `ZenApplication`.
- Dependency: [ZenSwift](https://github.com/roland19deschain/ZenSwift) (`Weak`, `[safe:]`, `AnyOptional`).
  Sibling libraries of the same author: ZenCoreGraphics, ZenGeometry, ZenUIKit — keep the major version
  of the shared ZenSwift dependency compatible with them.

## Layout

```
Package.swift
Sources/
  ApplicationVersion/   ApplicationVersionComparator
  Concurrency/          Dispatcher (execute a block once per token or object)
  Extensions/Combine/   AnyPublisher(error:)
  Formatters/           FriendlyNumberFormatter
  LocalFilePath/        LocalFilePath, LocalFilePathError, internal LocalFilePathBuilder (path normalization)
  Models/               ApplicationError, PresentationStyle, FeedbackEmailModel, UserType
  Navigation/           ApplicationNavigator (UIKit: iOS, tvOS, visionOS only)
  Operations/           AsyncOperation<Value, Progress>
  PropertyWrappers/     @ThreadSafe, @UserDefaultsStorage, internal UserDefaultsValueReader
  Tools/                ExecutionTimeAuditor, MemoryPressureMonitor, FrameTracker (UIKit: iOS, tvOS, visionOS only)
  ViewModels/           ListViewModel, GroupedListViewModel, GroupedListSectionProtocol
Tests/                  XCTest target, one file per area
```

## Build & test

```bash
swift build
swift test
# every platform must compile, not only macOS:
xcodebuild -scheme ZenApplication -destination 'generic/platform=iOS' build
xcodebuild -scheme ZenApplication -destination 'generic/platform=tvOS' build
xcodebuild -scheme ZenApplication -destination 'generic/platform=watchOS' build
```

After code changes, build and run the tests to verify them; the build must stay free of warnings.

## Conventions

### Files and naming
- One type or feature per file, placed in a folder named after its area (see the layout).
- Extensions of system types are named `<Type>+<Feature>.swift` and placed in `Sources/Extensions/<Framework>/`.
- Every file imports only what it needs. UIKit code is wrapped in `#if os(iOS) || os(tvOS) || os(visionOS)`,
  so the package compiles on macOS and watchOS too.

### Code style
- Indent with **tabs**.
- Blank lines keep the Xcode indentation: inside `{ ... }` a blank line consists of as many tabs as there are
  enclosing braces (one inside a type or an extension, two inside its method). Blank lines at the top level stay empty.
  Never strip this whitespace.
- Annotate the type of a local constant or variable when the compiler has to infer it from a non-trivial
  expression: arithmetic, `??`, ternary operators, collection literals, chains of closures
  (`let elapsedTime: TimeInterval = floor((currentTime - lastCheckTime) * 10_000) / 10`).
  Do not annotate when the type is obvious: initializer calls, properties and methods with a known result type,
  casts and optional bindings of them (`let start = Date()`, `guard let url = bundle.url(...)`).
- Avoid `static` stored properties and helper methods: keep constants and logic in instance properties and methods,
  or in a separate helper type whose instance does the work (`LocalFilePathBuilder().normalizedPath(from:)`,
  `UserDefaultsValueReader<T>().value(forKey:in:)`). Static convenience constructors such as `static var empty: Self`
  are fine; `Dispatcher` keeps a private static storage because its public API is static.
- Public extensions are declared as `public extension Type { ... }` with a blank line
  after the opening brace and before the closing brace.
- Long calls are split one argument per line (see existing files).
- Group declarations with `// MARK: - <Section>` comments.

### Public API
- The library is consumed by other projects: **do not rename, remove or change signatures/behaviour
  of public declarations** unless explicitly requested. Additive changes are fine.
- When a public declaration is renamed on request, remove the old name: do not keep it as a deprecated alias
  (`@available(*, deprecated, renamed:)`) unless the maintainer explicitly asks for one.
- Everything meant for consumers must be `public`.
- Value types conform to `Sendable` and `Equatable` (and `Hashable` where it is natural) whenever possible;
  generic types conform conditionally (`where T: Sendable`).

### Concurrency (Swift 6)
- No mutable global or static stored state: shared state lives in a lock-protected storage object
  (see `Dispatcher`) or behind `Mutex` from the `Synchronization` module.
- `@unchecked Sendable` is allowed only with a comment explaining which lock protects the state.
- UIKit-facing types are `@MainActor` (e.g. `FrameTracker`, `ApplicationNavigator.openApplicationSettings()`).
- `AsyncOperation` calls its handlers on the response queue, so `Value` and `Progress` must be `Sendable`.

### Documentation
Every declaration has a `///` doc comment (no `/** */` blocks) in the following order:

````swift
/// One-sentence summary of what the declaration returns or does.
///
/// Optional discussion: edge cases, `nil` results, threading, preconditions.
///
/// ```swift
/// ApplicationVersionComparator().compare("1.9.0", "1.10.0") // .orderedAscending
/// ```
///
/// - Parameters:
///   - lhsVersion: The version on the left side of the comparison.
///   - rhsVersion: The version on the right side of the comparison.
/// - Returns: The ordering relationship between the versions.
func compare(_ lhsVersion: String, _ rhsVersion: String) -> ComparisonResult
````

- Use `- Parameter name:` for a single parameter and `- Parameters:` with an indented list for several.
- Use `- Returns:`, `- Throws:`, `- Warning:` (crashes, deadlocks, exceptions).
- Code examples use fenced ```` ```swift ```` blocks; the results in examples must be correct
  (cover them with tests).
- Refer to code with backticks (`nil`, `true`, `URL`), write "a Boolean value" for `Bool` results.
- Overrides and members that implement protocol requirements inherit their documentation.

## Repository rules
- Do not commit, push, tag or create branches unless the maintainer explicitly asks; leave changes in the working tree for review.
- Releases: commits go to `develop`, `master` is fast-forwarded to `develop`, the release is a lightweight
  tag in the `MAJOR.MINOR.PATCH` format (e.g. `3.0.0`) pushed together with both branches.
- `LICENSE` intentionally has no year in the copyright line.
