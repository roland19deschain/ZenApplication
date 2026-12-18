import XCTest
@testable import ZenApplication

final class LocalFilePathTests: XCTestCase {
	
	// MARK: - Normalization
	
	func testRelativePathIsNormalized() {
		XCTAssertEqual(
			LocalFilePath(root: .caches, relativePath: "/images//../avatar.png").relativePath,
			"images/avatar.png"
		)
		XCTAssertEqual(
			LocalFilePath(root: .documents, relativePath: "  \\audio\\./narration.m4a \n").relativePath,
			"audio/narration.m4a"
		)
		XCTAssertEqual(
			LocalFilePath(root: .documents, relativePath: "file:///var/mobile/file.txt").relativePath,
			"var/mobile/file.txt"
		)
	}
	
	func testAssignedRelativePathIsNormalized() {
		// The setter used to store the path as is, so it could point outside the root directory.
		var file: LocalFilePath = LocalFilePath(root: .documents, relativePath: "notes.txt")
		file.relativePath = "../../Library/Preferences/secret.plist"
		XCTAssertEqual(file.relativePath, "Library/Preferences/secret.plist")
	}
	
	func testDecodedRelativePathIsNormalized() throws {
		// The synthesized decoder used to bypass the normalization.
		let json: Data = Data(#"{"root":"documents","relativePath":"../../etc/passwd"}"#.utf8)
		let file: LocalFilePath = try JSONDecoder().decode(LocalFilePath.self, from: json)
		XCTAssertEqual(file.relativePath, "etc/passwd")
		XCTAssertEqual(file.root, .documents)
	}
	
	// MARK: - Persistence
	
	func testPersistedStringRoundTrip() throws {
		let file: LocalFilePath = LocalFilePath(root: .applicationSupport, relativePath: "db/main.sqlite")
		XCTAssertEqual(file.persistedString, "applicationSupport:db/main.sqlite")
		XCTAssertEqual(try LocalFilePath(persistedString: file.persistedString), file)
	}
	
	func testPersistedStringErrors() {
		XCTAssertThrowsError(try LocalFilePath(persistedString: "no-colon")) { error in
			XCTAssertEqual(error as? LocalFilePathError, .invalidFormat("no-colon"))
		}
		XCTAssertThrowsError(try LocalFilePath(persistedString: "desktop:file.txt")) { error in
			XCTAssertEqual(error as? LocalFilePathError, .unknownRoot("desktop"))
		}
	}
	
	func testCodableRoundTrip() throws {
		let file: LocalFilePath = LocalFilePath(root: .documents, relativePath: "images/abc.png")
		let data: Data = try JSONEncoder().encode(file)
		XCTAssertEqual(try JSONDecoder().decode(LocalFilePath.self, from: data), file)
	}
	
	// MARK: - URL
	
	func testURLOfSandboxDirectory() throws {
		let file: LocalFilePath = LocalFilePath(root: .caches, relativePath: "images/abc.png")
		let url: URL = try file.url
		XCTAssertTrue(url.path.hasSuffix("/images/abc.png"))
		XCTAssertTrue(url.isFileURL)
	}
	
	func testURLOfMissingBundleResourceThrows() {
		let file: LocalFilePath = LocalFilePath(root: .bundle, relativePath: "missing.json")
		XCTAssertThrowsError(try file.url) { error in
			XCTAssertEqual(error as? LocalFilePathError, .bundleResourceNotFound("missing.json"))
		}
	}
	
	// MARK: - Convenience
	
	func testEmptyAndFileExists() async {
		XCTAssertTrue(LocalFilePath.empty.isEmpty)
		let emptyExists: Bool = await LocalFilePath.empty.fileExists
		XCTAssertFalse(emptyExists)
		let missing: LocalFilePath = LocalFilePath(root: .caches, relativePath: UUID().uuidString)
		let missingExists: Bool = await missing.fileExists
		XCTAssertFalse(missingExists)
	}
	
}
