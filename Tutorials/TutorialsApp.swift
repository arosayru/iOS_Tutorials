import SwiftUI

@main
struct TutorialsApp: App {
    // True while the launch screen is showing
    @State private var isLaunching = true

    var body: some Scene {
        WindowGroup {
            ZStack {
                HomeView()

                if isLaunching {
                    LaunchView {
                        withAnimation(.easeInOut(duration: 0.5)) {
                            isLaunching = false
                        }
                    }
                    .transition(.opacity)
                    .zIndex(1)
                }
            }
            .preferredColorScheme(.dark)
        }
    }
}
