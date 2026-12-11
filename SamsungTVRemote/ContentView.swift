import SwiftUI

struct ContentView: View {
    @Environment(SamsungTVClient.self) private var tvClient
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            RemoteView()
                .tabItem {
                    Label("Пульт", systemImage: "av.remote.fill")
                }
                .tag(0)

            AppsView()
                .tabItem {
                    Label("Приложения", systemImage: "square.grid.2x2.fill")
                }
                .tag(1)

            SettingsView()
                .tabItem {
                    Label("Настройки", systemImage: "gearshape.fill")
                }
                .tag(2)
        }
        .tint(.cyan)
        .onAppear {
            if !tvClient.tvIP.isEmpty {
                tvClient.connect()
            }
        }
    }
}
