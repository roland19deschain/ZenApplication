# ZenApplication

[![Swift 6.4](https://img.shields.io/badge/Swift-6.4-orange.svg)](https://swift.org)
[![Platforms](https://img.shields.io/badge/platforms-iOS%20%7C%20tvOS%20%7C%20macOS%20%7C%20watchOS-lightgrey.svg)](https://swift.org)
[![Swift Package Manager](https://img.shields.io/badge/SPM-compatible-brightgreen.svg)](https://swift.org/package-manager/)
[![License](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

ZenApplication is a collection of reusable components for Swift applications: persistent references to local files,
list view models, thread-safe and `UserDefaults`-backed property wrappers, asynchronous operations,
version comparison, number formatting, common models and debugging tools.

## Requirements

- **iOS** 26.0+ / **tvOS** 26.0+ / **watchOS** 26.0+ / **macOS** 26.0+
- Xcode with Swift 6.4+
- Depends on [ZenSwift](https://github.com/roland19deschain/ZenSwift) (resolved automatically by SPM)

## Installation

ZenApplication is distributed via [Swift Package Manager](https://swift.org/package-manager/):

```swift
dependencies: [
	.package(url: "https://github.com/roland19deschain/ZenApplication.git", from: "3.0.0")
]
```

Then add the `ZenApplication` product to your target and `import ZenApplication`.

## Components

| Area | API | Purpose |
| --- | --- | --- |
| Local files | `LocalFilePath`, `LocalFilePathError` | Persist a root directory and a relative path, resolve the URL in the current sandbox, check that the file exists. |
| Versions | `ApplicationVersionComparator` | Compare dot-separated numeric versions without integer overflow. |
| Lists | `ListViewModel`, `GroupedListViewModel`, `GroupedListSectionProtocol` | Immutable list models with safe access to sections and items. |
| Preferences | `@UserDefaultsStorage` | Store a value in `UserDefaults.standard` and observe it with Combine. |
| Synchronization | `@ThreadSafe`, `Dispatcher` | Guard a value with a lock; execute a block once per token or live object. |
| Operations | `AsyncOperation<Value, Progress>` | A base class for `Operation` subclasses that finish asynchronously, with progress and result callbacks. |
| Formatting | `FriendlyNumberFormatter` | Abbreviate numbers with the `K`, `M`, `G`, `T`, `P` and `E` suffixes. |
| Navigation | `ApplicationNavigator`, `PresentationStyle` | Open the settings of the application (iOS, tvOS, visionOS); push or modal presentation. |
| Models | `ApplicationError`, `UserType`, `FeedbackEmailModel` | Common errors, user categories and feedback email data. |
| Combine | `AnyPublisher(error:)` | A publisher that fails immediately with an `ApplicationError`. |
| Diagnostics | `ExecutionTimeAuditor`, `MemoryPressureMonitor`, `FrameTracker` | Measure execution time, print memory pressure events and dropped frames (`FrameTracker`: iOS, tvOS, visionOS). |

All value types are `Sendable` and `Equatable` (generic ones — when their elements are).
Every public declaration is documented: use Quick Help in Xcode (⌥-click) for details and examples.

## Usage

### Persistent file references

Store a relative reference instead of an absolute sandbox URL, which changes between installations:

```swift
let file = LocalFilePath(root: .documents, relativePath: "audio/narration.m4a")

let storedValue = file.persistedString // "documents:audio/narration.m4a"
let restoredFile = try LocalFilePath(persistedString: storedValue)
let url = try restoredFile.url
let exists = await restoredFile.fileExists
```

Available roots are `.documents`, `.caches`, `.applicationSupport` and `.bundle`. Relative paths are normalized:
leading slashes, repeated separators and `.` / `..` segments are removed, so a path cannot point outside its root.

### Application versions

```swift
let comparator = ApplicationVersionComparator()

comparator.compare("1.9.0", "1.10.0") // .orderedAscending
comparator.compare("1.2", "1.2.0") // .orderedSame
```

Missing or empty components count as zero, leading zeroes are ignored and only the leading digits of a component
are compared, so `1.2-beta` equals `1.2`. Semantic Versioning prerelease precedence is not implemented.

### List models

```swift
let items: ListViewModel<String> = ["First", "Second"]

items[0] // "First"
items[10] // nil

for item in items {
	print(item)
}
```

For sectioned data, conform the section model to `GroupedListSectionProtocol` and create
`GroupedListViewModel(sections:)`. It provides safe access to sections by index and to items by a two-component
`IndexPath`, counts and searches for sections and items.

### User defaults

```swift
struct Preferences {
	@UserDefaultsStorage(key: "soundEnabled")
	var soundEnabled: Bool = true
}

var preferences = Preferences()
preferences.soundEnabled = false
preferences.$soundEnabled.publisher // emits the current value and every write through the wrapper
```

Optional properties can use `@UserDefaultsStorage(key:)` without an initial value; assigning `nil` removes the key,
so the property returns its default value again.
Values must be property list types supported by `UserDefaults`.

### Thread-safe values

```swift
final class Counter: @unchecked Sendable {
	@ThreadSafe var value: Int = 0

	func increment() {
		_value.mutate { $0 += 1 }
	}
}
```

The getter and the setter take the lock separately; use `mutate(_:)` for read-modify-write operations.
The value lives in a shared lock-protected storage, so copies of the wrapper refer to the same value.

### Asynchronous operations

Subclass `AsyncOperation<Value, Progress>`, override `main()` and call `finish(_:)` with a value or an error
when the work is done; report progress with `notify(progress:)`. The handlers are called on `responseQueue`,
`.main` by default. Only the first `finish(_:)` or `cancel()` takes effect, even when they race on several threads;
cancelling finishes the operation with `ApplicationError.operationCanceled`.

```swift
final class DownloadOperation: AsyncOperation<Data, Double>, @unchecked Sendable {
	override func main() {
		download { result in
			switch result {
			case .success(let data): self.finish(data)
			case .failure(let error): self.finish(error)
			}
		}
	}
}

let operation = DownloadOperation(responseQueue: .main) { result in
	print(result)
}
OperationQueue().addOperation(operation)
```

### Diagnostics

- `ExecutionTimeAuditor().evaluate(iterations:of:)` returns the average execution time of a closure, in seconds.
- Keep a `MemoryPressureMonitor` or a `FrameTracker`, call `start()` to begin printing events and `stop()` to end.
  Both can be started again after they are stopped and stop automatically when deallocated.

## License

ZenApplication is released under an MIT license. See [LICENSE](LICENSE) for more information.
