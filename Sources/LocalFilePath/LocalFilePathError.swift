import Foundation

/// An error that occurs while resolving or restoring a `LocalFilePath`.
public enum LocalFilePathError: Error, Sendable, Equatable, Hashable {
	/// The bundle does not contain a resource at the given relative path.
	case bundleResourceNotFound(String)
	/// A base directory URL was requested for the `bundle` root, which has no such directory.
	case bundleURLGenerationFailure
	/// The persisted string does not have the `root:relativePath` format.
	case invalidFormat(String)
	/// The persisted string contains a root that is not one of the `LocalFilePath.Root` cases.
	case unknownRoot(String)
}

// MARK: - LocalizedError

extension LocalFilePathError: LocalizedError {
	
	public var errorDescription: String? {
		switch self {
		case .bundleResourceNotFound(let path):
			"Bundle resource not found: \(path)"
		case .bundleURLGenerationFailure:
			"Bundle URL generation failure"
		case .invalidFormat(let path):
			"Invalid LocalFilePath format: \(path)"
		case .unknownRoot(let root):
			"Unknown LocalFilePath root: \(root)"
		}
	}
	
}
