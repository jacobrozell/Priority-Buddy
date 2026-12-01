import SwiftUI

@main
struct PriorityBuddyApp: App {
    @StateObject private var session: AppSession

    init() {
        let session = AppSession()
        _session = StateObject(wrappedValue: session)
        NotificationRouter.bind(session)
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(session)
                .preferredColorScheme(session.colorScheme)
                .onOpenURL { session.handle(url: $0) }
        }
    }
}
