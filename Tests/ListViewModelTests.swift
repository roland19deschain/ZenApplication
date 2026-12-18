import XCTest
@testable import ZenApplication

final class ListViewModelTests: XCTestCase {
	
	// MARK: - Nested Types
	
	private struct Section: GroupedListSectionProtocol {
		let title: String
		let items: [String]
	}
	
	// MARK: - ListViewModel
	
	func testListViewModelAccess() {
		let model: ListViewModel<String> = ["First", "Second"]
		XCTAssertEqual(model[0], "First")
		XCTAssertNil(model[10])
		XCTAssertNil(model[-1])
		XCTAssertEqual(model.count, 2)
		XCTAssertFalse(model.isEmpty)
		XCTAssertTrue(ListViewModel<String>.empty.isEmpty)
		XCTAssertEqual(Array(model), ["First", "Second"])
		XCTAssertEqual(model.firstIndex(where: { $0.hasPrefix("S") }), 1)
		XCTAssertEqual(model.first(where: { $0.hasPrefix("F") }), "First")
		XCTAssertEqual(model, ListViewModel(items: ["First", "Second"]))
	}
	
	// MARK: - GroupedListViewModel
	
	func testGroupedListViewModelAccess() {
		let model: GroupedListViewModel<Section> = [
			Section(title: "A", items: ["Alice", "Anna"]),
			Section(title: "B", items: ["Bob"])
		]
		XCTAssertEqual(model[1]?.title, "B")
		XCTAssertNil(model[2])
		XCTAssertEqual(model[[0, 1]], "Anna")
		XCTAssertNil(model[[5, 0]])
		XCTAssertNil(model[[0, 5]])
		XCTAssertEqual(model.sectionsCount, 2)
		XCTAssertEqual(model.itemsCount, 3)
		XCTAssertFalse(model.isEmpty)
		XCTAssertTrue(GroupedListViewModel<Section>.empty.isEmpty)
		XCTAssertEqual(model.map(\.title), ["A", "B"])
	}
	
	func testGroupedListViewModelRequiresTwoComponentIndexPath() {
		// The first and the last components used to be taken from index paths of any length.
		let model: GroupedListViewModel<Section> = [
			Section(title: "A", items: ["Alice", "Anna"])
		]
		XCTAssertNil(model[IndexPath(index: 0)])
		XCTAssertNil(model[[0, 0, 1]])
		XCTAssertNil(model[IndexPath()])
	}
	
	func testGroupedListViewModelIntrospection() {
		let bob: Section = Section(title: "B", items: ["Bob"])
		let model: GroupedListViewModel<Section> = [
			Section(title: "A", items: ["Alice", "Anna"]),
			bob
		]
		XCTAssertEqual(model.index(of: bob), 1)
		XCTAssertEqual(model.index(where: { $0.title == "A" }), 0)
		XCTAssertEqual(model.indexPath(of: "Bob"), [1, 0])
		XCTAssertEqual(model.indexPath(where: { $0.hasPrefix("An") }), [0, 1])
		XCTAssertNil(model.indexPath(of: "Carol"))
	}
	
	func testGroupedListViewModelBuilder() {
		let model: GroupedListViewModel<Section> = [
			Section(title: "A", items: ["Alice"]),
			Section(title: "B", items: [])
		]
		let filtered: GroupedListViewModel<Section> = GroupedListViewModel(primaryModel: model) { sections in
			sections.filter { !$0.items.isEmpty }
		}
		XCTAssertEqual(filtered.sectionsCount, 1)
		XCTAssertEqual(filtered[0]?.title, "A")
	}
	
}
