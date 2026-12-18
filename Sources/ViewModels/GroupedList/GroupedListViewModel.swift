import Foundation
import ZenSwift

/// An immutable model of a list grouped into sections, with safe access to sections and items.
///
/// ```swift
/// let model: GroupedListViewModel<ContactsSection> = [
/// 	ContactsSection(letter: "A", items: ["Alice", "Anna"]),
/// 	ContactsSection(letter: "B", items: ["Bob"])
/// ]
/// model[1]?.letter // "B"
/// model[[0, 1]] // "Anna"
/// model[[5, 0]] // nil
/// model.itemsCount // 3
/// ```
public struct GroupedListViewModel<
	SectionModel: GroupedListSectionProtocol
>: Equatable {
	
	// MARK: - Subscriptions
	
	/// Returns the section at the given index, or `nil` if the index is out of bounds.
	///
	/// - Parameter index: The index of the section.
	public subscript(index: Int) -> SectionModel? {
		sections[safe: index]
	}
	
	/// Returns the item at the given index path, or `nil` if the index path is out of bounds.
	///
	/// - Parameter indexPath: The two-component index path: the index of the section and the index of the item.
	///   Index paths with another number of components return `nil`.
	public subscript(indexPath: IndexPath) -> SectionModel.ItemModel? {
		guard indexPath.count == 2 else {
			return nil
		}
		return sections[safe: indexPath[0]]?.items[safe: indexPath[1]]
	}
	
	// MARK: - Computed Properties
	
	/// A Boolean value indicating whether the model has no sections.
	public var isEmpty: Bool {
		sections.isEmpty
	}
	
	/// The number of sections.
	public var sectionsCount: Int {
		sections.count
	}
	
	/// The total number of items in all sections.
	public var itemsCount: Int {
		sections.reduce(0) {
			$0 + $1.items.count
		}
	}
	
	// MARK: - Stored Properties
	
	private let sections: [SectionModel]
	
	// MARK: - Life Cycle
	
	/// Creates a model with the given sections.
	///
	/// - Parameter sections: The sections, in display order.
	public init(sections: [SectionModel]) {
		self.sections = sections
	}
	
	/// Creates a model with the sections built from the sections of another model.
	///
	/// ```swift
	/// let filtered = GroupedListViewModel(primaryModel: model) { sections in
	/// 	sections.filter { !$0.items.isEmpty }
	/// }
	/// ```
	///
	/// - Parameters:
	///   - primaryModel: The model whose sections are passed to `builder`.
	///   - builder: The closure that returns the sections of the new model.
	public init(
		primaryModel: Self,
		builder: ([SectionModel]) -> [SectionModel]
	) {
		self.sections = builder(primaryModel.sections)
	}
	
}

// MARK: - Introspection

public extension GroupedListViewModel where
SectionModel: Equatable,
SectionModel.ItemModel: Equatable {
	
	/// Returns the index of the first section equal to the given one.
	///
	/// - Parameter sectionModel: The section to search for.
	/// - Returns: The index of the section, or `nil` if the model does not contain it.
	func index(
		of sectionModel: SectionModel
	) -> Int? {
		sections.firstIndex(of: sectionModel)
	}
	
	/// Returns the index of the first section that satisfies the given predicate.
	///
	/// - Parameter predicate: The closure that returns `true` for the section to search for.
	/// - Returns: The index of the section, or `nil` if no section satisfies the predicate.
	func index(
		where predicate: (SectionModel) -> Bool
	) -> Int? {
		sections.firstIndex(where: predicate)
	}
	
	/// Returns the index path of the first item equal to the given one.
	///
	/// - Parameter itemModel: The item to search for.
	/// - Returns: The two-component index path of the item, or `nil` if the model does not contain it.
	func indexPath(
		of itemModel: SectionModel.ItemModel
	) -> IndexPath? {
		for sectionIndex in 0..<sections.count {
			guard
				let itemIndex: Int = sections[sectionIndex].items.firstIndex(of: itemModel)
			else {
				continue
			}
			return [sectionIndex, itemIndex]
		}
		return nil
	}
	
	/// Returns the index path of the first item that satisfies the given predicate.
	///
	/// - Parameter predicate: The closure that returns `true` for the item to search for.
	/// - Returns: The two-component index path of the item, or `nil` if no item satisfies the predicate.
	func indexPath(
		where predicate: @escaping (SectionModel.ItemModel) -> Bool
	) -> IndexPath? {
		for sectionIndex in 0..<sections.count {
			guard
				let itemIndex: Int = sections[sectionIndex].items.firstIndex(where: predicate)
			else {
				continue
			}
			return [sectionIndex, itemIndex]
		}
		return nil
	}
	
}

// MARK: - Sequence

extension GroupedListViewModel: Sequence {
	
	public func makeIterator() -> AnyIterator<SectionModel> {
		var iterator: IndexingIterator<[SectionModel]> = sections.makeIterator()
		return AnyIterator {
			iterator.next()
		}
	}
	
}

// MARK: - ExpressibleByArrayLiteral

extension GroupedListViewModel: ExpressibleByArrayLiteral {
	
	public init(arrayLiteral elements: SectionModel...) {
		self.init(sections: elements)
	}
	
}

// MARK: - Sendable

extension GroupedListViewModel: Sendable where SectionModel: Sendable {}

// MARK: - Convenience

public extension GroupedListViewModel {
	
	/// A model without sections.
	static var empty: Self {
		GroupedListViewModel(sections: [])
	}
	
}
