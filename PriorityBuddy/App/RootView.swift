import SwiftUI

struct RootView: View {
    @EnvironmentObject private var session: AppSession

    var body: some View {
        Group {
            if session.snapshot.preferences.hasCompletedOnboarding {
                MainTabView()
            } else {
                OnboardingView()
            }
        }
        .background(Color.pbBackground.ignoresSafeArea())
        .tint(Color.pbBrand)
    }
}

struct MainTabView: View {
    @EnvironmentObject private var session: AppSession
    @State private var tab = LaunchFlags.screenshotTab
    @State private var focusPath = NavigationPath()

    var body: some View {
        TabView(selection: $tab) {
            TodayScreen()
                .tabItem { Label("Today", systemImage: "sun.max") }
                .tag(0)
            FocusScreen(path: $focusPath)
                .tabItem { Label("Focus", systemImage: "target") }
                .tag(1)
            ProgressScreen()
                .tabItem { Label("Progress", systemImage: "chart.bar") }
                .tag(2)
        }
        .onAppear {
            if LaunchFlags.opensFirstCategory,
               let id = session.snapshot.categories.min(by: { $0.sortIndex < $1.sortIndex })?.id {
                tab = 1
                focusPath = NavigationPath()
                focusPath.append(id)
            }
            consumePendingDeepLinks()
        }
        .onChange(of: session.showTodayFromWidget) { _, _ in consumePendingDeepLinks() }
        .onChange(of: session.deepLinkCategoryID) { _, _ in consumePendingDeepLinks() }
    }

    private func consumePendingDeepLinks() {
        if session.showTodayFromWidget {
            tab = 0
            session.showTodayFromWidget = false
        }
        if let id = session.deepLinkCategoryID {
            tab = 1
            focusPath = NavigationPath()
            focusPath.append(id)
            session.deepLinkCategoryID = nil
        }
    }
}
