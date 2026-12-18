import Foundation

/// The way a screen is presented.
public enum PresentationStyle: String, Sendable, Equatable, Hashable, CaseIterable {
	/// The screen is pushed onto a navigation stack.
	case push
	/// The screen is presented modally.
	case modal
}

// MARK: - Convenience

public extension PresentationStyle {
	
	/// A Boolean value indicating whether the style is `push`.
	var isPush: Bool {
		self == .push
	}
	
	/// A Boolean value indicating whether the style is `modal`.
	var isModal: Bool {
		self == .modal
	}
	
}
