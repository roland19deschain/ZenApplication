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
	
}
