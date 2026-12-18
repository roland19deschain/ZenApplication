import Foundation

/// A property wrapper that synchronizes access to the value with a lock.
///
/// The getter and the setter take the lock separately. Use `mutate(_:)` for a read-modify-write
/// operation that must hold the lock for the whole closure.
///
/// The value is stored in a shared lock-protected storage, so the wrapper can be read, written
/// and mutated from several threads at the same time, even through a constant.
///
/// ```swift
/// final class Counter: @unchecked Sendable {
/// 	@ThreadSafe var value: Int = 0
///
/// 	func increment() {
/// 		_value.mutate { $0 += 1 }
/// 	}
/// }
/// ```
///
/// - Important: Copies of the wrapper share the value: a copy of a structure that contains
///   a `@ThreadSafe` property refers to the same value as the original.
@propertyWrapper public struct ThreadSafe<T> {
	
	// MARK: - Computed Properties / Convenience
	
	/// The wrapper itself, to call `mutate(_:)` through the `$` prefix.
	public var projectedValue: ThreadSafe<T> {
		self
	}
	
	// MARK: - Stored Properties / Tools
	
	private let storage: Storage
	
	// MARK: - Stored Properties / Wrapped Value
	
	/// The value, read and written while the lock is held.
	public var wrappedValue: T {
		get {
			storage.synchronize { value in
				value
			}
		}
		nonmutating set {
			storage.synchronize { value in
				value = newValue
			}
		}
	}
	
	// MARK: - Life Cycle
	
	/// Creates a wrapper with the given initial value.
	///
	/// - Parameter wrappedValue: The initial value.
	public init(wrappedValue: T) {
		self.storage = Storage(value: wrappedValue)
	}
	
}

// MARK: - Atomic Operations

public extension ThreadSafe {
	
	/// Modifies the value with the given closure while the lock is held.
	///
	/// ```swift
	/// $counter.mutate { $0 += 1 }
	/// ```
	///
	/// - Parameter action: The closure that modifies the value.
	/// - Returns: The value returned by `action`.
	/// - Throws: The error thrown by `action`.
	@discardableResult func mutate<U>(
		_ action: (inout T) throws -> U
	) rethrows -> U {
		try storage.synchronize(action)
	}
	
}

// MARK: - Storage

private extension ThreadSafe {
	
	/// The value shared by the copies of the wrapper and the lock that protects it.
	final class Storage {
		
		// MARK: - Stored Properties
		
		private var value: T
		private let lock: NSRecursiveLock = NSRecursiveLock()
		
		// MARK: - Life Cycle
		
		init(value: T) {
			self.value = value
		}
		
		// MARK: - Synchronization
		
		/// Executes the closure with the value while the lock is held.
		func synchronize<U>(
			_ execute: (inout T) throws -> U
		) rethrows -> U {
			lock.lock()
			defer {
				lock.unlock()
			}
			return try execute(&value)
		}
		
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

/// `@unchecked Sendable` is safe: the shared value is accessed only while the lock of its storage is held.
extension ThreadSafe: @unchecked Sendable where T: Sendable {}
