import XCTest
import Combine
@testable import ZenApplication

final class PropertyWrappersTests: XCTestCase {
	
	// MARK: - ThreadSafe
	
	func testThreadSafeAccess() {
		@ThreadSafe var value: Int = 1
		XCTAssertEqual(value, 1)
		value = 2
		XCTAssertEqual(value, 2)
		let doubled: Int = _value.mutate { value in
			value *= 2
			return value
		}
		XCTAssertEqual(doubled, 4)
		XCTAssertEqual(value, 4)
		XCTAssertEqual(ThreadSafe(wrappedValue: 4), _value)
	}
	
	func testThreadSafeCopiesShareValue() {
		@ThreadSafe var value: Int = 1
		// A copy used to get its own value but share the lock of the original.
		var copy: ThreadSafe<Int> = _value
		copy.wrappedValue = 5
		XCTAssertEqual(value, 5)
		$value.mutate { $0 += 1 }
		XCTAssertEqual(copy.wrappedValue, 6)
	}
	
	func testThreadSafeConcurrentMutations() {
		let counter: ThreadSafe<Int> = ThreadSafe(wrappedValue: 0)
		DispatchQueue.concurrentPerform(iterations: 1_000) { _ in
			counter.mutate { $0 += 1 }
		}
		XCTAssertEqual(counter.wrappedValue, 1_000)
	}
	
	// MARK: - UserDefaultsStorage
	
	func testUserDefaultsStorage() {
		let key: String = "ZenApplicationTests." + UUID().uuidString
		defer {
			UserDefaults.standard.removeObject(forKey: key)
		}
		@UserDefaultsStorage(key: key) var value: Int = 1
		XCTAssertEqual(value, 1)
		XCTAssertTrue($value.isDefault)
		var received: [Int] = []
		let cancellable: AnyCancellable = $value.publisher.sink { received.append($0) }
		value = 5
		XCTAssertEqual(value, 5)
		XCTAssertFalse($value.isDefault)
		XCTAssertEqual(UserDefaults.standard.integer(forKey: key), 5)
		XCTAssertEqual(received, [1, 5])
		cancellable.cancel()
	}
	
	func testUserDefaultsStorageOfOptionalRemovesKey() {
		let key: String = "ZenApplicationTests." + UUID().uuidString
		defer {
			UserDefaults.standard.removeObject(forKey: key)
		}
		@UserDefaultsStorage(key: key) var value: String?
		XCTAssertNil(value)
		value = "text"
		XCTAssertEqual(value, "text")
		value = nil
		XCTAssertNil(value)
		XCTAssertNil(UserDefaults.standard.object(forKey: key))
	}
	
	func testUserDefaultsStorageOfOptionalWithDefaultValue() {
		let key: String = "ZenApplicationTests." + UUID().uuidString
		defer {
			UserDefaults.standard.removeObject(forKey: key)
		}
		@UserDefaultsStorage(key: key) var value: Int? = 5
		var received: [Int?] = []
		let cancellable: AnyCancellable = $value.publisher.sink { received.append($0) }
		// The default value used to be lost: a missing object was cast to `Int?` as `nil`.
		XCTAssertEqual(value, 5)
		value = 7
		XCTAssertEqual(value, 7)
		value = nil
		XCTAssertEqual(value, 5)
		XCTAssertTrue($value.isDefault)
		XCTAssertEqual(received, [5, 7, 5])
		cancellable.cancel()
	}
	
}
