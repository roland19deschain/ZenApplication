#if os(iOS) || os(tvOS) || os(visionOS)
import UIKit

/// Opens system screens related to the application.
///
/// Available on iOS, tvOS and visionOS.
///
/// ```swift
/// ApplicationNavigator().openApplicationSettings()
/// ```
public struct ApplicationNavigator: Sendable, Equatable, Hashable {
	
	// MARK: - Life Cycle
	
	/// Creates a navigator.
	public init() {}
	
	// MARK: - Actions
	
	/// Opens the settings of the application in the Settings app.
	@MainActor public func openApplicationSettings() {
		guard let url: URL = URL(string: UIApplication.openSettingsURLString) else {
			return
		}
		UIApplication.shared.open(url)
	}
	
}
#endif
