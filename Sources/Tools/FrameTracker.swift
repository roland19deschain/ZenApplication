#if os(iOS) || os(tvOS) || os(visionOS)
import UIKit

/// Prints the frames dropped by the main run loop, for debugging.
///
/// A frame is considered dropped when the time between two display link callbacks
/// is longer than the duration of a frame at the current refresh rate.
/// Available on iOS, tvOS and visionOS.
///
/// ```swift
/// let tracker = FrameTracker()
/// tracker.start()
/// // ...
/// tracker.stop()
/// ```
@MainActor public final class FrameTracker {
	
	// MARK: - Stored Properties / Values
	
	private var firstCheckTime: TimeInterval = 0
	private var lastCheckTime: TimeInterval = 0
	
	// MARK: - Stored Properties / Tools
	
	private lazy var link: CADisplayLink = CADisplayLink(
		target: self,
		selector: #selector(update(link:))
	)
	
	// MARK: - Life Cycle
	
	/// Creates a tracker. Call `start()` to begin tracking.
	public init() {}
	
}

// MARK: - Controls

public extension FrameTracker {
	
	/// Starts tracking the frames on the main run loop.
	func start() {
		link.add(
			to: .main,
			forMode: .common
		)
	}
	
	/// Stops tracking the frames.
	func stop() {
		link.invalidate()
		firstCheckTime = 0
		lastCheckTime = 0
	}
	
}

// MARK: - Update

private extension FrameTracker {
	
	/// Prints a message if the time since the previous callback is longer than the duration of a frame.
	@objc func update(link: CADisplayLink) {
		if lastCheckTime == 0 {
			firstCheckTime = link.timestamp
			lastCheckTime = link.timestamp
		}
		let timePerFrame: TimeInterval = (link.targetTimestamp - link.timestamp) * 1_000
		let currentTime: TimeInterval = link.timestamp
		let elapsedTime: TimeInterval = floor((currentTime - lastCheckTime) * 10_000) / 10
		let totalElapsedTime: TimeInterval = currentTime - firstCheckTime
		
		if elapsedTime > timePerFrame {
			let delta: TimeInterval = elapsedTime - timePerFrame
			print("Frame(s) was dropped with elapsed time of \(elapsedTime) at \(totalElapsedTime), delta: \(delta), duration: \(link.duration)")
		}
		lastCheckTime = link.timestamp
	}
	
}
#endif
