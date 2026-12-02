import SwiftUI

@main
struct LensEmulationApp: App {
    @State private var environment = AppEnvironment.makeMock()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(environment)
                .preferredColorScheme(.dark)
                .tint(Theme.accent)
        }
    }
}
