import ManagedSettings
import Foundation

final class CloseAction: ShieldActionDelegate {
    private var response: ShieldActionResponse {
        #if PRAYER_DIRECT_OPEN || compiler(>=6.4)
        if #available(iOS 26.5, *) { return .openParentalControlsApp }
        #endif
        return .close
    }

    override func handle(action: ShieldAction, for application: ApplicationToken,
                         completionHandler: @escaping (ShieldActionResponse) -> Void) {
        completionHandler(response)
    }
    override func handle(action: ShieldAction, for webDomain: WebDomainToken,
                         completionHandler: @escaping (ShieldActionResponse) -> Void) {
        completionHandler(response)
    }
    override func handle(action: ShieldAction, for category: ActivityCategoryToken,
                         completionHandler: @escaping (ShieldActionResponse) -> Void) {
        completionHandler(response)
    }
}
