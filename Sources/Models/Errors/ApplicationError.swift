import Foundation

/// A common error of application components.
public enum ApplicationError: Error, Sendable, Equatable, Hashable {
	/// An object was deallocated before the operation that depends on it finished.
	case earlyDeallocation
	/// The operation was canceled.
	case operationCanceled
	/// The operation cannot be performed in the current state.
	case operationImpossible
	/// The data cannot be mapped to a model; the associated value describes the failed field or key path.
	case mappingFailure(String)
	/// The requested object does not exist.
	case objectNotFound
	/// An object with the same identity already exists.
	case objectAlreadyExist
	/// The data is invalid or corrupted.
	case incorrectData
	/// The user denied the action.
	case prohibitedByUser
	/// The network is not reachable.
	case networkUnavailable
	/// The version of the application is no longer supported by the server.
	case clientVersionIsDeprecated
	/// The application does not have the permissions required for the action.
	case missingPermissions
	/// The string cannot be converted to a URL; the associated value is the string.
	case invalidURL(String)
}
