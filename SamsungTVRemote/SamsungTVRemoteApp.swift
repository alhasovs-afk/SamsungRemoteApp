import SwiftUI

@main
struct SamsungTVRemoteApp: App {
    @State private var tvClient = SamsungTVClient()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(tvClient)
                .preferredColorScheme(.dark)
        }
    }
}
