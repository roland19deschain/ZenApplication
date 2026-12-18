import Foundation
import ZenSwift

/// An immutable model of a flat list, with safe access to items.
///
/// ```swift
/// let items: ListViewModel<String> = ["First", "Second"]
/// items[0] // "First"
/// items[10] // nil
/// items.count // 2
/// ```
public struct ListViewModel<ItemModel> {
	
	// MARK: - Subscriptions
	
	/// Returns the item at the given index, or `nil` if the index is out of bounds.
	///
	/// - Parameter index: The index of the item.
	public subscript(index: Int) -> ItemModel? {
		items[safe: index]
	}
	
	// MARK: - Computed Properties
	
	/// A Boolean value indicating whether the list has no items.
	public var isEmpty: Bool {
		items.isEmpty
	}
	
	/// The number of items.
	public var count: Int {
		items.count
	}
	
	// MARK: - Stored Properties
	
	private let items: [ItemModel]
	
	// MARK: - Life Cycle
	
	/// Creates a model with the given items.
	///
	/// - Parameter items: The items, in display order.
	public init(items: [ItemModel]) {
		self.items = items
	}
	
}

// MARK: - Equatable

extension ListViewModel: Equatable where ItemModel: Equatable {}

// MARK: - Sendable

extension ListViewModel: Sendable where ItemModel: Sendable {}

// MARK: - Introspection

public extension ListViewModel {
	
	/// Returns the index of the first item that satisfies the given predicate.
	///
	/// - Parameter predicate: The closure that returns `true` for the item to search for.
	/// - Returns: The index of the item, or `nil` if no item satisfies the predicate.
	func firstIndex(
		where predicate: (ItemModel) -> Bool
	) -> Int? {
		items.firstIndex(where: predicate)
	}
	
	/// Returns the first item that satisfies the given predicate.
	///
	/// - Parameter predicate: The closure that returns `true` for the item to search for.
	/// - Returns: The item, or `nil` if no item satisfies the predicate.
	func first(
		where predicate: (ItemModel) -> Bool
	) -> ItemModel? {
		items.first(where: predicate)
	}
	
}

// MARK: - Sequence

extension ListViewModel: Sequence {
	
	public func makeIterator() -> AnyIterator<ItemModel> {
		var iterator: IndexingIterator<[ItemModel]> = items.makeIterator()
		return AnyIterator {
			iterator.next()
		}
	}
	
}

// MARK: - ExpressibleByArrayLiteral

extension ListViewModel: ExpressibleByArrayLiteral {
	
	public init(arrayLiteral elements: ItemModel...) {
		self.init(items: elements)
	}
	
}

// MARK: - Convenience

public extension ListViewModel {
	
	/// A model without items.
	static var empty: Self {
		ListViewModel(items: [])
	}
	
}
