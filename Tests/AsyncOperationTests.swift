import XCTest
@testable import ZenApplication

final class AsyncOperationTests: XCTestCase {
	
	// MARK: - Nested Types
	
	/// Reports progress and finishes with a value asynchronously.
	private final class ValueOperation: AsyncOperation<Int, Double>, @unchecked Sendable {
		
		override func main() {
			notify(progress: 0.5)
			DispatchQueue.global().async {
				self.finish(42)
			}
		}
		
	}
	
	/// Finishes from two threads at the same time.
	private final class RacingOperation: AsyncOperation<Int, Double>, @unchecked Sendable {
		
		override func main() {
			DispatchQueue.concurrentPerform(iterations: 2) { index in
				if index == 0 {
					finish(index)
				} else {
					cancel()
				}
			}
		}
		
	}
	
	// MARK: - Tests
	
	func testOperationFinishesWithValue() {
		let progressExpectation: XCTestExpectation = expectation(description: "progress")
		let completionExpectation: XCTestExpectation = expectation(description: "completion")
		let operation: ValueOperation = ValueOperation(
			progressHandler: { progress in
				XCTAssertEqual(progress, 0.5)
				progressExpectation.fulfill()
			},
			completionHandler: { result in
				XCTAssertEqual(try? result.get(), 42)
				completionExpectation.fulfill()
			}
		)
		let queue: OperationQueue = OperationQueue()
		queue.addOperation(operation)
		wait(for: [progressExpectation, completionExpectation], timeout: 5)
		queue.waitUntilAllOperationsAreFinished()
		XCTAssertTrue(operation.isFinished)
		XCTAssertFalse(operation.isExecuting)
	}
	
	func testCancelledOperationFinishesWithError() {
		let completionExpectation: XCTestExpectation = expectation(description: "completion")
		let operation: ValueOperation = ValueOperation { result in
			guard case .failure(let error) = result else {
				return XCTFail("The operation must fail")
			}
			XCTAssertEqual(error as? ApplicationError, .operationCanceled)
			completionExpectation.fulfill()
		}
		operation.cancel()
		let queue: OperationQueue = OperationQueue()
		queue.addOperation(operation)
		wait(for: [completionExpectation], timeout: 5)
		queue.waitUntilAllOperationsAreFinished()
		XCTAssertTrue(operation.isFinished)
	}
	
	func testRacingFinishCallsCompletionOnce() {
		// The check of the state and the transition to `finished` used to be separate steps,
		// so concurrent `finish(_:)` and `cancel()` both called the completion handler.
		let responseQueue: DispatchQueue = DispatchQueue(label: "AsyncOperationTests.response")
		let counter: CompletionCounter = CompletionCounter()
		let queue: OperationQueue = OperationQueue()
		let operations: [RacingOperation] = (0..<200).map { _ in
			RacingOperation(responseQueue: responseQueue) { _ in
				counter.increment()
			}
		}
		queue.addOperations(operations, waitUntilFinished: true)
		responseQueue.sync {}
		XCTAssertEqual(counter.value, operations.count)
		XCTAssertTrue(operations.allSatisfy(\.isFinished))
	}
	
}

// MARK: - Helpers

/// Counts completion handler calls made on a serial queue.
private final class CompletionCounter: @unchecked Sendable {
	
	private var count: Int = 0
	private let lock: NSLock = NSLock()
	
	var value: Int {
		lock.withLock { count }
	}
	
	func increment() {
		lock.withLock { count += 1 }
	}
	
}
