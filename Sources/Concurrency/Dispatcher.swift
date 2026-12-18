import Foundation
import ZenSwift

/// Executes blocks of code only once per token or per live object.
///
/// The state is shared by the whole process and protected by a lock,
/// so the methods can be called from any thread.
///
/// ```swift
/// Dispatcher.executeOnce(token: "com.example.onboarding") {
/// 	print("Shown only once")
/// }
/// ```
public struct Dispatcher: Sendable, Equatable {
	
	// MARK: - Stored Properties
	
	private static let storage: Storage = Storage()
	
	// MARK: - Dispatch
	
	/// Executes the block associated with the given token only once during the lifetime of the process.
	///
	/// The block is executed synchronously on the calling thread while the lock is held,
	/// so concurrent calls with the same token wait until the first block finishes
	/// and do not execute their blocks.
	///
	/// - Warning: Calling `executeOnce` from within `block` deadlocks.
	/// - Parameters:
	///   - token: A unique identifier of the block, e.g. a reverse DNS style name or a UUID string.
	///   - block: The block to execute.
	public static func executeOnce(
		token: String,
		block: () -> Void
	) {
		storage.executeOnce(
			token: token,
			block: block
		)
	}
	
	/// Executes the block associated with the given object only once while the object is alive.
	///
	/// Objects are compared by identity and referenced weakly, so the block can be executed again
	/// for a new object, even if it reuses the address of a deallocated one. The block is executed
	/// synchronously on the calling thread while the lock is held.
	///
	/// - Warning: Calling `executeOnce` from within `block` deadlocks.
	/// - Parameters:
	///   - object: The object the block is associated with.
	///   - block: The block to execute.
	public static func executeOnce(
		for object: AnyObject,
		block: () -> Void
	) {
		storage.executeOnce(
			for: object,
			block: block
		)
	}
	
}

// MARK: - Storage

private extension Dispatcher {
	
	/// The tokens and objects whose blocks have already been executed.
	///
	/// `@unchecked Sendable` is safe: the mutable state is accessed only while `lock` is held.
	final class Storage: @unchecked Sendable {
		
		// MARK: - Stored Properties
		
		private var objects: [Weak<AnyObject>] = []
		private var tokens: Set<String> = []
		private let lock: NSLock = NSLock()
		
		// MARK: - Dispatch
		
		func executeOnce(
			token: String,
			block: () -> Void
		) {
			lock.lock()
			defer {
				lock.unlock()
			}
			guard tokens.insert(token).inserted else {
				return
			}
			block()
		}
		
		func executeOnce(
			for object: AnyObject,
			block: () -> Void
		) {
			lock.lock()
			defer {
				lock.unlock()
			}
			objects.cleanUp()
			guard !objects.contains(object) else {
				return
			}
			objects.append(Weak(object))
			block()
		}
		
	}
	
}
