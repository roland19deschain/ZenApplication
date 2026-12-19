import Foundation

/// The data of a feedback email: the recipient, the subject and the body.
///
/// ```swift
/// let email = FeedbackEmailModel(
/// 	address: "support@example.com",
/// 	subject: "Feedback"
/// )
/// ```
public struct FeedbackEmailModel: Sendable, Equatable, Hashable {
	
	// MARK: - Stored Properties / Values
	
	/// The email address of the recipient.
	public let address: String
	/// The subject of the email, or `nil` to leave it empty.
	public let subject: String?
	/// The body of the email, or `nil` to leave it empty.
	public let body: String?
	
	// MARK: - Life Cycle
	
	/// Creates the data of a feedback email.
	///
	/// - Parameters:
	///   - address: The email address of the recipient.
	///   - subject: The subject of the email.
	///   - body: The body of the email.
	public init(
		address: String,
		subject: String? = nil,
		body: String? = nil
	) {
		self.address = address
		self.subject = subject
		self.body = body
	}
	
}
