import Foundation

/// Formats integers into short human-readable strings with metric suffixes.
///
/// Numbers starting from one thousand are divided by the largest suitable power of one thousand,
/// rounded to one decimal place and followed by a suffix: `K`, `M`, `G`, `T`, `P` or `E`.
///
/// ```swift
/// let formatter = FriendlyNumberFormatter()
/// formatter.string(from: 950) // "950"
/// formatter.string(from: 1_500) // "1.5 K"
/// formatter.string(from: 2_300_000) // "2.3 M"
/// ```
public struct FriendlyNumberFormatter: Sendable, Equatable, Hashable {
	
	// MARK: - Stored Properties / Values
	
	private static let thousand: CLongLong = 1_000
	private static let million: CLongLong = 1_000_000
	private static let billion: CLongLong = 1_000_000_000
	private static let trillion: CLongLong = 1_000_000_000_000
	private static let quadrillion: CLongLong = 1_000_000_000_000_000
	private static let quintillion: CLongLong = 1_000_000_000_000_000_000
	
	// MARK: - Life Cycle
	
	/// Creates a formatter.
	public init() {}
	
}

// MARK: - Format

public extension FriendlyNumberFormatter {
	
	/// Returns a short string representation of the given number.
	///
	/// - Parameter number: The number to format.
	/// - Returns: The number as is if it is less than one thousand,
	///   otherwise the number divided by a power of one thousand followed by a suffix.
	func string(from number: CLongLong) -> String {
		switch number {
		case Self.thousand..<Self.million:
			text(number: number, divider: Self.thousand) + " K"
		case Self.million..<Self.billion:
			text(number: number, divider: Self.million) + " M"
		case Self.billion..<Self.trillion:
			text(number: number, divider: Self.billion) + " G"
		case Self.trillion..<Self.quadrillion:
			text(number: number, divider: Self.trillion) + " T"
		case Self.quadrillion..<Self.quintillion:
			text(number: number, divider: Self.quadrillion) + " P"
		case Self.quintillion...:
			text(number: number, divider: Self.quintillion) + " E"
		default:
			"\(number)"
		}
	}
	
}

// MARK: - Text

private extension FriendlyNumberFormatter {
	
	/// Returns the quotient of the given numbers rounded to one decimal place.
	func text(
		number: CLongLong,
		divider: CLongLong
	) -> String {
		String(format: "%.1f", Double(number) / Double(divider))
	}
	
}
