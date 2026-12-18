import Foundation
import Synchronization

/// Prints the memory pressure events of the system, for debugging.
///
/// The monitor can be started again after it is stopped. It stops automatically when deallocated.
///
/// ```swift
/// let monitor = MemoryPressureMonitor()
/// monitor.start()
/// // ...
/// monitor.stop()
/// ```
public final class MemoryPressureMonitor: Sendable {
	
	// MARK: - Stored Properties / Tools
	
	/// The source of the current monitoring session, or `nil` while the monitor is stopped.
	private let dispatchSource: Mutex<DispatchSourceMemoryPressure?> = Mutex(nil)
	
	// MARK: - Life Cycle
	
	/// Creates a monitor. Call `start()` to begin monitoring.
	public init() {}
	
	deinit {
		stop()
	}
	
}

// MARK: - Controls

public extension MemoryPressureMonitor {
	
	/// A Boolean value indicating whether the monitor is started.
	var isMonitoring: Bool {
		dispatchSource.withLock { dispatchSource in
			dispatchSource != nil
		}
	}
	
	/// Starts monitoring the memory pressure events. Does nothing if the monitor is already started.
	func start() {
		dispatchSource.withLock { dispatchSource in
			guard dispatchSource == nil else {
				return
			}
			let source = DispatchSource.makeMemoryPressureSource(
				eventMask: .all
			)
			let logger = MemoryPressureEventLogger()
			// The handler retains the source until it is cancelled in `stop()`.
			source.setEventHandler {
				guard !source.isCancelled else {
					return
				}
				logger.log(source.data)
			}
			source.activate()
			dispatchSource = source
		}
	}
	
	/// Stops monitoring the memory pressure events. Does nothing if the monitor is not started.
	func stop() {
		dispatchSource.withLock { dispatchSource in
			dispatchSource?.cancel()
			dispatchSource = nil
		}
	}
	
}

// MARK: - MemoryPressureEventLogger

/// Prints the descriptions of memory pressure events.
private struct MemoryPressureEventLogger: Sendable {
	
	/// Prints the description of the memory pressure event.
	func log(_ event: DispatchSource.MemoryPressureEvent) {
		switch event {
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
