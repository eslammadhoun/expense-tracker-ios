import Foundation
import Testing

struct AppConfigurationTests {
    /// Raising the minimum version would silently drop users, so it must be a deliberate change.
    @Test func supportsIOS18() {
        #expect(Bundle.main.object(forInfoDictionaryKey: "MinimumOSVersion") as? String == "18.0")
    }
}
