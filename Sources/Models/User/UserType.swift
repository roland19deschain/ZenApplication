import Foundation

/// The category of a user by their access level.
public enum UserType: String, Sendable, Equatable, Hashable, CaseIterable {
	/// A user without paid access.
	case regular
	/// A user with a subscription.
	case subscriber
	/// A user with premium access.
	case premium
}

// MARK: - Convenience

public extension UserType {
	
	/// A Boolean value indicating whether the user is `regular`.
	var isRegular: Bool {
		self == .regular
	}
	
	/// A Boolean value indicating whether the user is a `subscriber`.
	var isSubscriber: Bool {
		self == .subscriber
	}
	
	/// A Boolean value indicating whether the user is `premium`.
	var isPremium: Bool {
		self == .premium
	}
	
	/// A Boolean value indicating whether the user paid: is a `subscriber` or `premium`.
	var isPayer: Bool {
		switch self {
		case .regular:
			false
		case .subscriber, .premium:
			true
		}
	}
	
}
