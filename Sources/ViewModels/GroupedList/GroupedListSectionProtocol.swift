import Foundation

/// A section of a `GroupedListViewModel`: a group of items.
///
/// ```swift
/// struct ContactsSection: GroupedListSectionProtocol {
/// 	let letter: Character
/// 	let items: [String]
/// }
/// ```
public protocol GroupedListSectionProtocol: Equatable where ItemModel: Equatable {
	/// The type of the items of the section.
	associatedtype ItemModel
	/// The items of the section, in display order.
	var items: [ItemModel] { get }
}
