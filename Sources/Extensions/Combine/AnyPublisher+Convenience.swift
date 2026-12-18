import Combine

public extension AnyPublisher where Failure == Error {
	
	/// Creates a publisher that immediately terminates with the given error.
	///
	/// ```swift
	/// func loadProfile() -> AnyPublisher<String, Error> {
	/// 	AnyPublisher(error: .networkUnavailable)
	/// }
	/// ```
	///
	/// - Parameter error: The error the publisher fails with.
	init(error: ApplicationError) {
		self.init(
			Fail(error: error).eraseToAnyPublisher()
		)
	}
	
}
