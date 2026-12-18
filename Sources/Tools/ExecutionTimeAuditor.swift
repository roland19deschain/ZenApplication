import Foundation

/// Measures the execution time of synchronous code.
///
/// The time is measured with a monotonic clock, so changes of the system time do not affect the result.
///
/// ```swift
/// let seconds = ExecutionTimeAuditor().evaluate(iterations: 10) {
/// 	_ = (0..<1_000).map { $0 * 2 }
/// }
/// ```
public struct ExecutionTimeAuditor: Sendable, Equatable, Hashable {
	
	// MARK: - Life Cycle
	
	/// Creates an auditor.
	public init() {}
	
}

// MARK: - Controls

public extension ExecutionTimeAuditor {
	
	/// Executes the closure the given number of times and returns the average execution time.
	///
	/// - Parameters:
	///   - iterations: The number of times to execute the closure. If it is not positive,
	///     the closure is not executed and the method returns `0`.
	///   - reducePrinting: Pass `false` to print the duration of every iteration and the average duration.
	///   - closure: The code to measure.
	/// - Returns: The average execution time, in seconds.
	@discardableResult func evaluate(
		iterations: Int = 1,
		reducePrinting: Bool = true,
		of closure: () -> Void
	) -> TimeInterval {
		guard iterations > 0 else {
			return 0
		}
		var average: TimeInterval = 0.0
		for _ in 0..<iterations {
			average += evaluate(
				closure,
				reducePrinting: reducePrinting
			)
		}
		average /= TimeInterval(iterations)
		if !reducePrinting {
			print("Average execution took \(String(format: "%.10f", average)) seconds")
		}
		return average
	}
	
}

// MARK: - Evaluate

private extension ExecutionTimeAuditor {
	
	/// Executes the closure once and returns its execution time, in seconds.
	func evaluate(
		_ closure: () -> Void,
		reducePrinting: Bool
	) -> TimeInterval {
		let duration: Duration = ContinuousClock().measure(closure)
		let executionTime: TimeInterval = TimeInterval(duration.components.seconds)
		+ TimeInterval(duration.components.attoseconds) / 1e18
		if !reducePrinting {
			print("Execution took \(String(format: "%.10f", executionTime)) seconds")
		}
		return executionTime
	}
	
}
