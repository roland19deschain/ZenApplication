import Foundation

/// A base class for operations that perform asynchronous work.
///
/// An operation queue considers the operation finished only when `finish(_:)` is called,
/// not when `main()` returns, so the work can complete in a callback.
///
/// - Override `main()` to start the work.
/// - Call `notify(progress:)` when a part of the work is done.
/// - Call `finish(_:)` with a value or an error when the work is finished.
///
/// Cancelling the operation finishes it with `ApplicationError.operationCanceled`.
///
/// ```swift
/// final class DownloadOperation: AsyncOperation<Data, Double>, @unchecked Sendable {
/// 	override func main() {
/// 		download { result in
/// 			switch result {
/// 			case .success(let data): self.finish(data)
/// 			case .failure(let error): self.finish(error)
/// 			}
/// 		}
/// 	}
/// }
/// ```
///
/// `@unchecked Sendable` is safe: the state is accessed through the concurrent `stateQueue` with barrier writes.
open class AsyncOperation<Value: Sendable, Progress: Sendable>: Operation, @unchecked Sendable {
	
	// MARK: - Nested Types
	
	/// The state of the operation and its key for the KVO notifications of `Operation`.
	private enum State: String {
		case ready = "isReady"
		case executing = "isExecuting"
		case finished = "isFinished"
	}
	
	// MARK: - Computed Properties - Models
	
	private var state: State {
		get {
			stateQueue.sync {
				_state
			}
		}
		set {
			let oldValue: State = state
			willChangeValue(forKey: state.rawValue)
			willChangeValue(forKey: newValue.rawValue)
			stateQueue.sync(flags: .barrier) {
				_state = newValue
			}
			didChangeValue(forKey: state.rawValue)
			didChangeValue(forKey: oldValue.rawValue)
		}
	}
	
	// MARK: - Stored Properties - Models
	
	private var _state: State = .ready
	/// Whether `finish(_:)` or `cancel()` has already claimed the completion of the executing operation.
	private var _isFinishing: Bool = false
	
	// MARK: - Stored Properties - Queues
	
	private let stateQueue: DispatchQueue
	private let responseQueue: DispatchQueue
	
	// MARK: - Stored Properties - Closures
	
	private let progressHandler: ((Progress) -> Void)?
	private let completionHandler: (Result<Value, Error>) -> Void
	
	// MARK: - Life Cycle
	
	/// Creates an operation.
	///
	/// - Parameters:
	///   - responseQueue: The queue the handlers are called on.
	///   - progressHandler: The closure called with the progress passed to `notify(progress:)`.
	///   - completionHandler: The closure called once with the result passed to `finish(_:)`.
	public init(
		responseQueue: DispatchQueue = .main,
		progressHandler: ((Progress) -> Void)? = nil,
		completionHandler: @escaping (Result<Value, Error>) -> Void
	) {
		self.stateQueue = Self.makeStateQueue()
		self.responseQueue = responseQueue
		
		self.progressHandler = progressHandler
		self.completionHandler = completionHandler
	}
	
	/// Creates an operation.
	///
	/// A designated initializer, so that subclasses can keep calling it until they move to the new spelling.
	///
	/// - Parameters:
	///   - responceQueue: The queue the handlers are called on.
	///   - progressHandler: The closure called with the progress passed to `notify(progress:)`.
	///   - completionHandler: The closure called once with the result passed to `finish(_:)`.
	@available(*, deprecated, renamed: "init(responseQueue:progressHandler:completionHandler:)")
	public init(
		responceQueue: DispatchQueue,
		progressHandler: ((Progress) -> Void)? = nil,
		completionHandler: @escaping (Result<Value, Error>) -> Void
	) {
		self.stateQueue = Self.makeStateQueue()
		self.responseQueue = responceQueue
		
		self.progressHandler = progressHandler
		self.completionHandler = completionHandler
	}
	
	/// Returns the concurrent queue that protects the state.
	private static func makeStateQueue() -> DispatchQueue {
		DispatchQueue(
			label: String(describing: Self.self) + "StateQueue",
			attributes: .concurrent
		)
	}
	
	// MARK: - Overriding
	
	open override var isReady: Bool {
		super.isReady && state == .ready
	}
	
	open override var isExecuting: Bool {
		state == .executing
	}
	
	open override var isAsynchronous: Bool {
		true
	}
	
	open override var isFinished: Bool {
		state == .finished
	}
	
	open override func start() {
		state = .executing
		guard !isCancelled else {
			finish(ApplicationError.operationCanceled)
			return
		}
		main()
	}
	
	open override func cancel() {
		super.cancel()
		finish(ApplicationError.operationCanceled)
	}
	
}

// MARK: - Controls

public extension AsyncOperation {
	
	/// Calls the progress handler with the given progress on the response queue.
	///
	/// - Parameter progress: The progress of the work.
	func notify(progress: Progress) {
		responseQueue.async {
			self.progressHandler?(progress)
		}
	}
	
	/// Finishes the executing operation with the given value.
	///
	/// The completion handler is called with the value on the response queue.
	/// Only the first call to `finish(_:)` or `cancel()` of the executing operation takes effect,
	/// even if they are made from several threads at the same time; the call is ignored
	/// if the operation is not executing.
	///
	/// - Parameter value: The result of the work.
	func finish(_ value: Value) {
		complete(with: .success(value))
	}
	
	/// Finishes the executing operation with the given error.
	///
	/// The completion handler is called with the error on the response queue.
	/// Only the first call to `finish(_:)` or `cancel()` of the executing operation takes effect,
	/// even if they are made from several threads at the same time; the call is ignored
	/// if the operation is not executing.
	///
	/// - Parameter error: The error the work failed with.
	func finish(_ error: Error) {
		complete(with: .failure(error))
	}
	
}

// MARK: - Completion

private extension AsyncOperation {
	
	/// Finishes the operation and calls the completion handler, if no other call has finished it yet.
	func complete(with result: Result<Value, Error>) {
		guard claimCompletion() else {
			return
		}
		state = .finished
		responseQueue.async {
			self.completionHandler(result)
		}
	}
	
	/// Atomically checks that the operation is executing and not finishing yet, and marks it as finishing.
	///
	/// - Returns: `true` if the caller must finish the operation, `false` if the call must be ignored.
	func claimCompletion() -> Bool {
		stateQueue.sync(flags: .barrier) {
			guard _state == .executing, !_isFinishing else {
				return false
			}
			_isFinishing = true
			return true
		}
	}
	
}
