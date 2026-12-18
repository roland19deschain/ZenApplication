import Foundation

/// A stable reference to a local file that does not depend on the absolute sandbox path.
///
/// The absolute paths of the sandbox directories change between app installations and updates,
/// so the reference stores a root directory and a path relative to it. Persist it with
/// `persistedString` (for example, in SQLite) or `Codable`, and resolve the absolute `url` when needed.
///
/// ```swift
/// let file = LocalFilePath(root: .documents, relativePath: "audio/narration.m4a")
/// file.persistedString // "documents:audio/narration.m4a"
/// let url = try file.url
/// ```
public struct LocalFilePath: Sendable, Equatable, Hashable, Codable {
	
	// MARK: - Nested Types
	
	/// The directory a relative path is resolved against.
	public enum Root: String, Sendable, Equatable, Hashable, Codable, CaseIterable {
		/// The user's documents directory.
		case documents
		/// The directory for discardable cache files.
		case caches
		/// The application support directory.
		case applicationSupport
		/// The resources of a bundle.
		case bundle
	}
	
	// MARK: - Stored Properties
	
	/// The directory the path is relative to.
	public var root: Root
	/// The POSIX-style path relative to the root directory, without a leading `/`, `..` segments or `file://`.
	///
	/// A new value is normalized the same way as in `init(root:relativePath:)`,
	/// so the path cannot point outside the root directory.
	public var relativePath: String {
		didSet {
			relativePath = LocalFilePathBuilder().normalizedPath(
				from: relativePath
			)
		}
	}
	
	// MARK: - Life Cycle
	
	/// Creates a reference to a file at the given path relative to the root directory.
	///
	/// The path is normalized: surrounding whitespace, the `file://` scheme and leading slashes are removed,
	/// backslashes are converted to slashes, repeated slashes are collapsed and `.` and `..` segments are dropped.
	///
	/// ```swift
	/// LocalFilePath(root: .caches, relativePath: "/images//../avatar.png").relativePath // "images/avatar.png"
	/// ```
	///
	/// - Parameters:
	///   - root: The directory the path is relative to.
	///   - relativePath: The path relative to the root directory.
	public init(
		root: Root,
		relativePath: String
	) {
		self.root = root
		self.relativePath = LocalFilePathBuilder().normalizedPath(
			from: relativePath
		)
	}
	
}

// MARK: - URL

public extension LocalFilePath {
	
	/// The absolute URL of the file resolved for the current environment, using the main bundle
	/// and the default file manager.
	///
	/// Resolving the URL does not create the file or its parent directories.
	///
	/// - Throws: `LocalFilePathError.bundleResourceNotFound` if the root is `bundle`
	///   and the main bundle does not contain the resource, or an error of `FileManager`
	///   if the root directory cannot be located.
	var url: URL {
		get throws {
			try url()
		}
	}
	
	/// Returns the absolute URL of the file resolved for the current environment.
	///
	/// Resolving the URL does not create the file or its parent directories.
	///
	/// - Parameters:
	///   - bundle: The bundle to look up resources in when the root is `bundle`.
	///   - fileManager: The file manager to locate the root directory with.
	/// - Returns: The absolute file URL.
	/// - Throws: `LocalFilePathError.bundleResourceNotFound` if the root is `bundle`
	///   and the bundle does not contain the resource, or an error of `FileManager`
	///   if the root directory cannot be located.
	func url(
		bundle: Bundle = .main,
		fileManager: FileManager = .default
	) throws -> URL {
		switch root {
		case .bundle:
			guard let url: URL = bundle.url(
				forResource: relativePath,
				withExtension: nil
			) else {
				throw LocalFilePathError.bundleResourceNotFound(relativePath)
			}
			return url
		default:
			return try baseURL(
				fileManager: fileManager
			).appendingPathComponent(
				relativePath,
				isDirectory: false
			)
		}
	}
	
	/// Returns the URL of the root directory.
	private func baseURL(fileManager: FileManager) throws -> URL {
		let directory: FileManager.SearchPathDirectory = switch root {
		case .documents: .documentDirectory
		case .caches: .cachesDirectory
		case .applicationSupport: .applicationSupportDirectory
		case .bundle: throw LocalFilePathError.bundleURLGenerationFailure
		}
		return try fileManager.url(
			for: directory,
			in: .userDomainMask,
			appropriateFor: nil,
			create: false
		)
	}
	
}

// MARK: - Persistence

public extension LocalFilePath {
	
	/// A stable string representation of the reference, suitable for persistence.
	///
	/// The string consists of the raw value of the root and the relative path separated by a colon.
	///
	/// ```swift
	/// LocalFilePath(root: .documents, relativePath: "images/abc.png").persistedString // "documents:images/abc.png"
	/// ```
	var persistedString: String {
		"\(root.rawValue):\(relativePath)"
	}
	
	/// Creates a reference from its persisted string representation.
	///
	/// The relative path is normalized the same way as in `init(root:relativePath:)`.
	///
	/// ```swift
	/// let file = try LocalFilePath(persistedString: "documents:images/abc.png")
	/// file.root // .documents
	/// file.relativePath // "images/abc.png"
	/// ```
	///
	/// - Parameter persistedString: The string returned by `persistedString`.
	/// - Throws: `LocalFilePathError.invalidFormat` if the string does not contain a colon,
	///   or `LocalFilePathError.unknownRoot` if the root is not one of the `Root` cases.
	init(persistedString: String) throws {
		guard let colon: String.Index = persistedString.firstIndex(of: ":") else {
			throw LocalFilePathError.invalidFormat(persistedString)
		}
		let rootPart: String = String(persistedString[..<colon])
		let pathPart: String = String(
			persistedString[persistedString.index(after: colon)...]
		)
		guard let root: Root = Root(rawValue: rootPart) else {
			throw LocalFilePathError.unknownRoot(rootPart)
		}
		self.root = root
		self.relativePath = LocalFilePathBuilder().normalizedPath(
			from: pathPart
		)
	}
	
}

// MARK: - Convenience

public extension LocalFilePath {
	
	/// A Boolean value indicating whether the relative path is empty.
	var isEmpty: Bool {
		relativePath.isEmpty
	}
	
	/// A Boolean value indicating whether a regular file exists at the resolved URL.
	///
	/// The check runs off the calling actor. It returns `false` for an empty path,
	/// for a directory and if the URL cannot be resolved.
	var fileExists: Bool {
		get async {
			await Task.detached(priority: .utility) {
				guard !self.isEmpty else {
					return false
				}
				guard let url: URL = try? self.url else {
					return false
				}
				var isDirectory: ObjCBool = false
				let exists: Bool = FileManager.default.fileExists(
					atPath: url.path,
					isDirectory: &isDirectory
				)
				return exists && !isDirectory.boolValue
			}.value
		}
	}
	
	/// A reference with an empty path in the documents directory.
	static var empty: Self {
		LocalFilePath(
			root: .documents,
			relativePath: ""
		)
	}
	
}

// MARK: - Codable

extension LocalFilePath {
	
	private enum CodingKeys: String, CodingKey {
		case root
		case relativePath
	}
	
	/// Creates a reference by decoding it, normalizing the relative path the same way
	/// as in `init(root:relativePath:)`, so decoded data cannot point outside the root directory.
	public init(from decoder: Decoder) throws {
		let container: KeyedDecodingContainer<CodingKeys> = try decoder.container(keyedBy: CodingKeys.self)
		self.init(
			root: try container.decode(Root.self, forKey: .root),
			relativePath: try container.decode(String.self, forKey: .relativePath)
		)
	}
	
}
