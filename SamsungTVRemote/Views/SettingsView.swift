import SwiftUI

struct SettingsView: View {
    @Environment(SamsungTVClient.self) private var tvClient
    @State private var isScanning = false
    @State private var discoveredTVs: [DiscoveredTV] = []

    var body: some View {
        @Bindable var client = tvClient

        NavigationStack {
            Form {
                Section("Автопоиск в Wi-Fi") {
                    Button {
                        scanNetwork()
                    } label: {
                        HStack {
                            Label("Найти телевизор Samsung", systemImage: "wifi.router")
                            Spacer()
                            if isScanning {
                                ProgressView()
                            }
                        }
                    }
                    .disabled(isScanning)

                    ForEach(discoveredTVs) { tv in
                        Button {
                            client.tvIP = tv.ip
                            if !tv.mac.isEmpty { client.tvMAC = tv.mac }
                            client.tvModel = tv.model
                            client.useSecureWSS = tv.tokenAuthSupported
                            client.connect()
                        } label: {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(tv.name)
                                    .font(.headline)
                                    .foregroundStyle(.primary)
                                Text("\(tv.model) • IP: \(tv.ip)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }

                Section("Параметры ТВ (UE49M6500)") {
                    HStack {
                        Text("IP адрес")
                        Spacer()
                        TextField("192.168.1.xxx", text: $client.tvIP)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                    }

                    HStack {
                        Text("MAC (для WoL)")
                        Spacer()
                        TextField("64:1C:B0:35:8B:B3", text: $client.tvMAC)
                            .textInputAutocapitalization(.characters)
                            .multilineTextAlignment(.trailing)
                    }

                    Toggle("Защищённый порт 8002 (WSS)", isOn: $client.useSecureWSS)

                    Button("Подключиться") {
                        client.connect()
                    }
                }

                Section("Сопряжение") {
                    HStack {
                        Text("Токен")
                        Spacer()
                        Text(client.pairingToken.isEmpty ? "Не сохранён" : "Сохранён")
                            .foregroundStyle(.secondary)
                    }
                    if !client.pairingToken.isEmpty {
                        Button("Сбросить токен", role: .destructive) {
                            client.pairingToken = ""
                        }
                    }
                }
            }
            .navigationTitle("Настройки")
        }
    }

    private func scanNetwork() {
        isScanning = true
        Task {
            discoveredTVs = await SSDPDiscovery.discover()
            isScanning = false
        }
    }
}
