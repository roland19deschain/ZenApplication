import Foundation

/// Formats integers into short human-readable strings with metric suffixes.
///
/// Numbers whose absolute value is at least one thousand are divided by the largest suitable power
/// of one thousand, rounded to one decimal place and followed by a suffix: `K`, `M`, `G`, `T`, `P` or `E`.
/// Negative numbers keep the minus sign.
///
/// ```swift
/// let formatter = FriendlyNumberFormatter()
/// formatter.string(from: 950) // "950"
/// formatter.string(from: 1_500) // "1.5 K"
/// formatter.string(from: 999_999) // "1.0 M"
/// formatter.string(from: -2_300_000) // "-2.3 M"
/// ```
public struct FriendlyNumberFormatter: Sendable, Equatable, Hashable {
	
	// MARK: - Nested Types
	
	/// A power of one thousand and its suffix.
	private struct Unit: Sendable {
		let divider: UInt64
		let suffix: String
	}
	
	// MARK: - Stored Properties / Values
	
	/// The units in ascending order.
	private static let units: [Unit] = [
		Unit(divider: 1_000, suffix: "K"),
		Unit(divider: 1_000_000, suffix: "M"),
		Unit(divider: 1_000_000_000, suffix: "G"),
		Unit(divider: 1_000_000_000_000, suffix: "T"),
		Unit(divider: 1_000_000_000_000_000, suffix: "P"),
		Unit(divider: 1_000_000_000_000_000_000, suffix: "E")
	]
	
	// MARK: - Life Cycle
	
	/// Creates a formatter.
	public init() {}
	
}

// MARK: - Format

public extension FriendlyNumberFormatter {
	
	/// Returns a short string representation of the given number.
	///
	/// - Parameter number: The number to format.
	/// - Returns: The number as is if its absolute value is less than one thousand,
	///   otherwise the number divided by a power of one thousand followed by a suffix.
	func string(from number: CLongLong) -> String {
		// The magnitude of `CLongLong.min` does not fit into `CLongLong`, but fits into `UInt64`.
		let magnitude: UInt64 = number.magnitude
		guard var index: Int = Self.units.lastIndex(where: { magnitude >= $0.divider }) else {
			return "\(number)"
		}
		var text: String = Self.text(
			magnitude: magnitude,
			divider: Self.units[index].divider
		)
		// Rounding can reach the next unit: 999_999 is "1000.0" thousands, which is "1.0" million.
		if text == "1000.0", Self.units.indices.contains(index + 1) {
			index += 1
			text = Self.text(
				magnitude: magnitude,
				divider: Self.units[index].divider
			)
		}
		let sign: String = number < 0 ? "-" : ""
		return sign + text + " " + Self.units[index].suffix
	}
	
}

// MARK: - Text

private extension FriendlyNumberFormatter {
	
	/// Returns the quotient of the given numbers rounded to one decimal place.
	static func text(
		magnitude: UInt64,
		divider: UInt64
	) -> String {
		String(format: "%.1f", Double(magnitude) / Double(divider))
	}
	
}
