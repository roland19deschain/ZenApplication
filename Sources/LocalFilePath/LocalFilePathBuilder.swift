import Foundation

/// Normalizes the relative paths of `LocalFilePath`.
struct LocalFilePathBuilder: Sendable, Equatable {
	
	/// Returns a normalized relative path.
	///
	/// Surrounding whitespace, the `file://` scheme and leading slashes are removed,
	/// backslashes are converted to slashes, repeated slashes are collapsed
	/// and `.` and `..` segments are dropped, so the path cannot point outside the root directory.
	///
	/// - Parameter raw: The path to normalize.
	/// - Returns: The normalized relative path.
	func normalizedPath(from raw: String) -> String {
		var string: String = raw.trimmingCharacters(in: .whitespacesAndNewlines)
		// Strip file:// if someone passes URL.absoluteString by mistake
		if string.hasPrefix("file://") {
			// Convert to URL then take path (best-effort)
			if let url: URL = URL(string: string) {
				string = url.path
			}
		}
		// Normalize path separators
		string = string.replacingOccurrences(of: "\\", with: "/")
		// Remove leading "/" to keep it relative
		while string.hasPrefix("/") {
			string.removeFirst()
		}
		// Collapse multiple slashes
		while string.contains("//") {
			string = string.replacingOccurrences(of: "//", with: "/")
		}
		// Prevent path traversal: drop "." and ".." segments
		let parts: [String.SubSequence] = string.split(separator: "/").filter {
			$0 != "." && $0 != ".."
		}
		return parts.joined(separator: "/")
	}
	
}
