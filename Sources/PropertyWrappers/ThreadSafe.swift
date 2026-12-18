import Foundation

/// A property wrapper that synchronizes access to the value with a lock.
///
/// The getter and the setter take the lock separately. Use `mutate(_:)` for a read-modify-write
/// operation that must hold the lock for the whole closure.
///
/// ```swift
/// struct Counter {
/// 	@ThreadSafe var value: Int = 0
///
/// 	mutating func increment() {
/// 		_value.mutate { $0 += 1 }
/// 	}
/// }
/// ```
@propertyWrapper public struct ThreadSafe<T> {
	
	// MARK: - Computed Properties / Convenience
	
	/// The wrapper itself, to call `mutate(_:)` through the `$` prefix.
	public var projectedValue: ThreadSafe<T> {
		self
	}
	
	// MARK: - Stored Properties / Values
	
	private var value: T
	
	// MARK: - Stored Properties / Tools
	
	private let lock: NSRecursiveLock = NSRecursiveLock()
	
	// MARK: - Stored Properties / Wrapped Value
	
	/// The value, read and written while the lock is held.
	public var wrappedValue: T {
		get {
			synchronize {
				value
			}
		}
		set {
			synchronize {
				value = newValue
			}
		}
	}
	
	// MARK: - Life Cycle
	
	/// Creates a wrapper with the given initial value.
	///
	/// - Parameter wrappedValue: The initial value.
	public init(wrappedValue: T) {
		self.value = wrappedValue
	}
	
}

// MARK: - Atomic Operations

public extension ThreadSafe {
	
	/// Modifies the value with the given closure while the lock is held.
	///
	/// ```swift
	/// _counter.mutate { $0 += 1 }
	/// ```
	///
	/// - Parameter action: The closure that modifies the value.
	/// - Returns: The value returned by `action`.
	/// - Throws: The error thrown by `action`.
	@discardableResult mutating func mutate<U>(
		_ action: (inout T) throws -> U
	) rethrows -> U {
		try synchronize {
			try action(&value)
		}
	}
	
}

// MARK: - Synchronization

private extension ThreadSafe {
	
	/// Executes the closure while the lock is held.
	@discardableResult func synchronize<U>(
		_ execute: () throws -> U
	) rethrows -> U {
		lock.lock()
		defer {
			lock.unlock()
		}
		return try execute()
	}
	
}

// MARK: - Equatable

extension ThreadSafe: Equatable where T: Equatable {
	
	public static func == (
		lhs: Self,
		rhs: Self
	) -> Bool {
		lhs.wrappedValue == rhs.wrappedValue
	}
	
}

// MARK: - Sendable

/// `@unchecked Sendable` is safe: the value is accessed only while the lock is held.
extension ThreadSafe: @unchecked Sendable where T: Sendable {}
