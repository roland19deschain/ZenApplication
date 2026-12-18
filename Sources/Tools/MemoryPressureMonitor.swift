import Foundation

/// Prints the memory pressure events of the system, for debugging.
///
/// ```swift
/// let monitor = MemoryPressureMonitor()
/// monitor.start()
/// // ...
/// monitor.stop()
/// ```
public final class MemoryPressureMonitor: Sendable {
	
	// MARK: - Stored Properties / Tools
	
	private let dispatchSource: DispatchSourceMemoryPressure = DispatchSource.makeMemoryPressureSource(
		eventMask: .all
	)
	
	// MARK: - Life Cycle
	
	/// Creates a monitor. Call `start()` to begin monitoring.
	public init() {
		dispatchSource.setEventHandler { [weak self] in
			guard let self, dispatchSource.isCancelled == false else {
				return
			}
			switch dispatchSource.data {
			case .normal:
				print("MemoryPressureMonitor: Normal")
			case .warning:
				print("MemoryPressureMonitor: Low memory warning")
			case .critical:
				print("MemoryPressureMonitor: Critical memory warning")
			default:
				print("MemoryPressureMonitor: Unknown Event")
			}
		}
	}
	
	deinit {
		dispatchSource.cancel()
	}
	
}

// MARK: - Controls

public extension MemoryPressureMonitor {
	
	/// Starts monitoring the memory pressure events.
	func start() {
		dispatchSource.activate()
	}
	
	/// Stops monitoring the memory pressure events.
	func stop() {
		dispatchSource.cancel()
	}
	
}
