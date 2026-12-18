import Foundation
import Combine
import ZenSwift

/// A property wrapper that stores the value in `UserDefaults.standard`.
///
/// The value must be a property list type supported by `UserDefaults`: `Data`, `String`, `Date`,
/// numbers, `Bool`, and arrays or dictionaries of them. Assigning `nil` to an optional value
/// removes the key, so the wrapper returns the default value again. The publisher emits the current value
/// and the value returned after every write through this wrapper.
///
/// ```swift
/// struct Preferences {
/// 	@UserDefaultsStorage(key: "soundEnabled")
/// 	var soundEnabled: Bool = true
/// }
/// ```
///
/// - Warning: Writing a value that is not a property list type raises an exception.
@propertyWrapper public struct UserDefaultsStorage<T> {
	
	// MARK: - Computed Properties / Convenience
	
	/// A Boolean value indicating whether the key is absent in the defaults,
	/// so the wrapper returns the default value.
	public var isDefault: Bool {
		recursiveLock.lock()
		defer {
			recursiveLock.unlock()
		}
		return storage.object(forKey: key) == nil
	}
	
	/// A publisher that emits the current value and the value returned after every write through the wrapper.
	///
	/// Writes made through other wrappers or directly to `UserDefaults` are not emitted.
	public var publisher: AnyPublisher<T, Never> {
		subject.eraseToAnyPublisher()
	}
	
	/// The wrapper itself, to access `publisher` and `isDefault` through the `$` prefix.
	public var projectedValue: UserDefaultsStorage<T> {
		self
	}
	
	// MARK: - Stored Properties / Tools
	
	private let key: String
	private let defaultValue: T
	private let subject: CurrentValueSubject<T, Never>
	private let storage: UserDefaults
	private let recursiveLock: NSRecursiveLock = NSRecursiveLock()
	
	// MARK: - Stored Properties / Wrapped Value
	
	/// The stored value, or the default value if the key is absent.
	public var wrappedValue: T {
		get {
			recursiveLock.lock()
			defer {
				recursiveLock.unlock()
			}
			return Self.storedValue(in: storage, forKey: key) ?? defaultValue
		}
		set {
			recursiveLock.lock()
			if let optional: AnyOptional = newValue as? AnyOptional, optional.isNil {
				storage.removeObject(forKey: key)
			} else {
				storage.set(newValue, forKey: key)
			}
			let value: T = Self.storedValue(in: storage, forKey: key) ?? defaultValue
			recursiveLock.unlock()
			subject.send(value)
		}
	}
	
	// MARK: - Life Cycle
	
	/// Creates a wrapper that stores the value for the given key.
	///
	/// - Parameters:
	///   - wrappedValue: The value returned while the key is absent.
	///   - key: The key in `UserDefaults`.
	public init(
		wrappedValue: T,
		key: String
	) {
		self.defaultValue = wrappedValue
		self.key = key
		let storage: UserDefaults = UserDefaults.standard
		self.storage = storage
		self.subject = CurrentValueSubject(
			Self.storedValue(in: storage, forKey: key) ?? wrappedValue
		)
	}
	
}

// MARK: - Stored Value

private extension UserDefaultsStorage {
	
	/// Returns the value stored for the key, or `nil` if the key is absent or the value has another type.
	///
	/// The absence of the key is checked before the cast: casting a missing object to an optional `T`
	/// succeeds with `nil` and would hide the default value.
	static func storedValue(
		in storage: UserDefaults,
		forKey key: String
	) -> T? {
		guard let object: Any = storage.object(forKey: key) else {
			return nil
		}
		return object as? T
	}
	
}

// MARK: - ExpressibleByNilLiteral

public extension UserDefaultsStorage where T: ExpressibleByNilLiteral {
	
	/// Creates a wrapper of an optional value that is `nil` while the key is absent.
	///
	/// - Parameter key: The key in `UserDefaults`.
	init(key: String) {
		self.init(
			wrappedValue: nil,
			key: key
		)
	}
	
}

// MARK: - Equatable

extension UserDefaultsStorage: Equatable where T: Equatable {
	
	public static func == (
		lhs: Self,
		rhs: Self
	) -> Bool {
		lhs.key == rhs.key && lhs.wrappedValue == rhs.wrappedValue
	}
	
}

// MARK: - Sendable

/// `@unchecked Sendable` is safe: `UserDefaults`, `CurrentValueSubject` and `NSRecursiveLock`
/// are thread-safe and the other stored properties are immutable.
extension UserDefaultsStorage: @unchecked Sendable where T: Sendable {}
