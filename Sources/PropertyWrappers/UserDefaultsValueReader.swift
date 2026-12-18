import Foundation

/// Reads values of a given type from `UserDefaults`.
struct UserDefaultsValueReader<T>: Sendable, Equatable {
	
	/// Returns the value stored for the key, or `nil` if the key is absent or the value has another type.
	///
	/// The absence of the key is checked before the cast: casting a missing object to an optional `T`
	/// succeeds with `nil` and would hide the default value of the caller.
	///
	/// - Parameters:
	///   - key: The key in the defaults.
	///   - storage: The defaults to read from.
	/// - Returns: The stored value, or `nil`.
	func value(
		forKey key: String,
		in storage: UserDefaults
	) -> T? {
		guard let object = storage.object(forKey: key) else {
			return nil
		}
		return object as? T
	}
	
}
