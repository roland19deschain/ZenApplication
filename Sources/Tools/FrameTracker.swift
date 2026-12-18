#if os(iOS) || os(tvOS) || os(visionOS)
import UIKit

/// Prints the frames dropped by the main run loop, for debugging.
///
/// A frame is considered dropped when the time between two display link callbacks
/// is longer than the duration of a frame at the current refresh rate.
/// The tracker can be started again after it is stopped. It stops automatically when deallocated.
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
	
	/// The display link of the current tracking session, or `nil` while the tracker is stopped.
	private var link: CADisplayLink?
	
	// MARK: - Life Cycle
	
	/// Creates a tracker. Call `start()` to begin tracking.
	public init() {}
	
	isolated deinit {
		link?.invalidate()
	}
	
}

// MARK: - Controls

public extension FrameTracker {
	
	/// A Boolean value indicating whether the tracker is started.
	var isTracking: Bool {
		link != nil
	}
	
	/// Starts tracking the frames on the main run loop. Does nothing if the tracker is already started.
	func start() {
		guard link == nil else {
			return
		}
		let link: CADisplayLink = CADisplayLink(
			target: DisplayLinkTarget(tracker: self),
			selector: #selector(DisplayLinkTarget.update(link:))
		)
		link.add(
			to: .main,
			forMode: .common
		)
		self.link = link
	}
	
	/// Stops tracking the frames. Does nothing if the tracker is not started.
	func stop() {
		link?.invalidate()
		link = nil
		firstCheckTime = 0
		lastCheckTime = 0
	}
	
}

// MARK: - Update

private extension FrameTracker {
	
	/// Prints a message if the time since the previous callback is longer than the duration of a frame.
	func update(link: CADisplayLink) {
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

// MARK: - DisplayLinkTarget

/// Forwards the display link callbacks to the tracker without retaining it:
/// a display link retains its target until it is invalidated.
@MainActor private final class DisplayLinkTarget: NSObject {
	
	// MARK: - Stored Properties
	
	private weak var tracker: FrameTracker?
	
	// MARK: - Life Cycle
	
	init(tracker: FrameTracker) {
		self.tracker = tracker
	}
	
	// MARK: - Update
	
	@objc func update(link: CADisplayLink) {
		tracker?.update(link: link)
	}
	
}
#endif
