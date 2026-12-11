import SwiftUI

struct AppsView: View {
    @Environment(SamsungTVClient.self) private var tvClient
    @State private var searchText = ""

    private let fallbackApps: [TVAppItem] = [
        TVAppItem(appId: "111299001912", name: "YouTube", icon: nil),
        TVAppItem(appId: "3201907018807", name: "Netflix", icon: nil),
        TVAppItem(appId: "3201910019365", name: "Prime Video", icon: nil),
        TVAppItem(appId: "org.tizen.browser", name: "Браузер", icon: nil)
    ]

    private var displayedApps: [TVAppItem] {
        let base = tvClient.installedApps.isEmpty ? fallbackApps : tvClient.installedApps
        if searchText.isEmpty { return base }
        return base.filter { $0.name.localizedCaseInsensitiveContains(searchText) }
    }

    var body: some View {
        NavigationStack {
            List {
                if tvClient.installedApps.isEmpty {
                    Section {
                        Text("Показаны базовые приложения. Нажмите обновить при активном подключении к ТВ, чтобы загрузить весь список с вашего UE49M6500.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }

                Section("Приложения") {
                    ForEach(displayedApps) { app in
                        Button {
                            tvClient.launchApp(appId: app.appId)
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: "app.fill")
                                    .font(.title3)
                                    .foregroundStyle(.cyan)
                                Text(app.name)
                                    .foregroundStyle(.primary)
                                Spacer()
                                Image(systemName: "play.circle")
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
            .searchable(text: $searchText, prompt: "Поиск приложения")
            .navigationTitle("Приложения ТВ")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        tvClient.fetchInstalledApps()
                    } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                }
            }
        }
    }
}
