import XCTest
@testable import ZenApplication

final class ToolsTests: XCTestCase {
	
	// MARK: - FriendlyNumberFormatter
	
	func testFriendlyNumberFormatter() {
		let formatter: FriendlyNumberFormatter = FriendlyNumberFormatter()
		XCTAssertEqual(formatter.string(from: 0), "0")
		XCTAssertEqual(formatter.string(from: 950), "950")
		XCTAssertEqual(formatter.string(from: 1_000), "1.0 K")
		XCTAssertEqual(formatter.string(from: 1_500), "1.5 K")
		XCTAssertEqual(formatter.string(from: 2_300_000), "2.3 M")
		XCTAssertEqual(formatter.string(from: 7_000_000_000), "7.0 G")
		XCTAssertEqual(formatter.string(from: CLongLong.max), "9.2 E")
	}
	
	func testFriendlyNumberFormatterRoundsToNextUnit() {
		// Rounding used to produce "1000.0 K" instead of "1.0 M".
		let formatter: FriendlyNumberFormatter = FriendlyNumberFormatter()
		XCTAssertEqual(formatter.string(from: 999), "999")
		XCTAssertEqual(formatter.string(from: 999_949), "999.9 K")
		XCTAssertEqual(formatter.string(from: 999_999), "1.0 M")
		XCTAssertEqual(formatter.string(from: 999_999_999), "1.0 G")
		XCTAssertEqual(formatter.string(from: 999_999_999_999_999_999), "1.0 E")
	}
	
	func testFriendlyNumberFormatterOfNegativeNumbers() {
		// Negative numbers used to be returned as is.
		let formatter: FriendlyNumberFormatter = FriendlyNumberFormatter()
		XCTAssertEqual(formatter.string(from: -950), "-950")
		XCTAssertEqual(formatter.string(from: -1_500), "-1.5 K")
		XCTAssertEqual(formatter.string(from: -2_300_000), "-2.3 M")
		XCTAssertEqual(formatter.string(from: CLongLong.min), "-9.2 E")
	}
	
	// MARK: - ExecutionTimeAuditor
	
	func testExecutionTimeAuditorRunsClosure() {
		var calls: Int = 0
		let average: TimeInterval = ExecutionTimeAuditor().evaluate(iterations: 3) {
			calls += 1
		}
		XCTAssertEqual(calls, 3)
		XCTAssertGreaterThanOrEqual(average, 0)
	}
	
	func testExecutionTimeAuditorWithoutIterations() {
		// A negative number of iterations used to crash on an invalid range, zero returned `NaN`.
		var calls: Int = 0
		XCTAssertEqual(ExecutionTimeAuditor().evaluate(iterations: 0) { calls += 1 }, 0)
		XCTAssertEqual(ExecutionTimeAuditor().evaluate(iterations: -1) { calls += 1 }, 0)
		XCTAssertEqual(calls, 0)
	}
	
	func testExecutionTimeAuditorMeasuresDuration() {
		let average: TimeInterval = ExecutionTimeAuditor().evaluate {
			Thread.sleep(forTimeInterval: 0.05)
		}
		XCTAssertGreaterThanOrEqual(average, 0.05)
		XCTAssertLessThan(average, 1)
	}
	
	// MARK: - FrameTracker
	
	#if os(iOS) || os(tvOS) || os(visionOS)
	@MainActor func testFrameTrackerIsReleasedWhileTracking() {
		// The display link used to retain the tracker, so a started tracker was never released.
		weak var weakTracker: FrameTracker?
		do {
			let tracker: FrameTracker = FrameTracker()
			tracker.start()
			XCTAssertTrue(tracker.isTracking)
			weakTracker = tracker
		}
		XCTAssertNil(weakTracker)
	}
	
	@MainActor func testFrameTrackerRestarts() {
		let tracker: FrameTracker = FrameTracker()
		tracker.start()
		tracker.stop()
		XCTAssertFalse(tracker.isTracking)
		// The invalidated display link used to be reused, so a stopped tracker could not be started again.
		tracker.start()
		XCTAssertTrue(tracker.isTracking)
		tracker.stop()
	}
	#endif
	
	// MARK: - MemoryPressureMonitor
	
	func testMemoryPressureMonitorReleasedWithoutStart() {
		// Releasing a monitor that was never started used to crash: an inactive dispatch source was released.
		var monitor: MemoryPressureMonitor? = MemoryPressureMonitor()
		XCTAssertEqual(monitor?.isMonitoring, false)
		monitor = nil
		XCTAssertNil(monitor)
	}
	
	func testMemoryPressureMonitorRestarts() {
		let monitor: MemoryPressureMonitor = MemoryPressureMonitor()
		monitor.start()
		monitor.start()
		XCTAssertTrue(monitor.isMonitoring)
		monitor.stop()
		XCTAssertFalse(monitor.isMonitoring)
		monitor.start()
		XCTAssertTrue(monitor.isMonitoring)
	}
	
	// MARK: - Dispatcher
	
	func testDispatcherExecutesTokenOnce() {
		let token: String = UUID().uuidString
		var calls: Int = 0
		Dispatcher.executeOnce(token: token) { calls += 1 }
		Dispatcher.executeOnce(token: token) { calls += 1 }
		XCTAssertEqual(calls, 1)
	}
	
	func testDispatcherExecutesOncePerObject() {
		let first: NSObject = NSObject()
		let second: NSObject = NSObject()
		var calls: Int = 0
		Dispatcher.executeOnce(for: first) { calls += 1 }
		Dispatcher.executeOnce(for: first) { calls += 1 }
		Dispatcher.executeOnce(for: second) { calls += 1 }
		XCTAssertEqual(calls, 2)
	}
	
	func testDispatcherIsThreadSafe() {
		let token: String = UUID().uuidString
		let counter: ThreadSafeCounter = ThreadSafeCounter()
		DispatchQueue.concurrentPerform(iterations: 100) { _ in
			Dispatcher.executeOnce(token: token) {
				counter.increment()
			}
		}
		XCTAssertEqual(counter.value, 1)
	}
	
	// MARK: - Models
	
	func testModelsConvenience() {
		XCTAssertTrue(UserType.regular.isRegular)
		XCTAssertFalse(UserType.regular.isPayer)
		XCTAssertTrue(UserType.subscriber.isPayer)
		XCTAssertTrue(UserType.premium.isPremium)
		XCTAssertTrue(PresentationStyle.push.isPush)
		XCTAssertTrue(PresentationStyle.modal.isModal)
		XCTAssertEqual(ApplicationError.invalidURL("a"), .invalidURL("a"))
		XCTAssertNotEqual(ApplicationError.invalidURL("a"), .invalidURL("b"))
		XCTAssertNotEqual(ApplicationError.objectNotFound, .incorrectData)
		let email: FeedbackEmailModel = FeedbackEmailModel(address: "support@example.com", subject: "Feedback")
		XCTAssertEqual(email.address, "support@example.com")
		XCTAssertEqual(email.subject, "Feedback")
		XCTAssertNil(email.body)
	}
	
}

// MARK: - Helpers

/// A counter that can be incremented from several threads.
private final class ThreadSafeCounter: @unchecked Sendable {
	
	private var count: Int = 0
	private let lock: NSLock = NSLock()
	
	var value: Int {
		lock.withLock { count }
	}
	
	func increment() {
		lock.withLock { count += 1 }
	}
	
}
