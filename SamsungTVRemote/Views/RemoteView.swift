import SwiftUI

struct RemoteView: View {
    @Environment(SamsungTVClient.self) private var tvClient
    enum NavMode: Int, CaseIterable {
    case dpad = 0
    case swipe = 1
    case mouse = 2
}

    @State private var navMode: NavMode = .dpad
    @State private var showNumpad = false
    @State private var showKeyboard = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    statusHeader
                    topActionRow
                    navigationBlock
                    volumeAndChannelRow
                    mediaControlsRow
                    colorButtonsRow
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle(tvClient.tvModel)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        showNumpad = true
                    } label: {
                        Image(systemName: "number.square")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showKeyboard = true
                    } label: {
                        Image(systemName: "keyboard")
                    }
                }
            }
            .sheet(isPresented: $showNumpad) {
                NumpadSheetView()
                    .presentationDetents([.medium])
            }
            .sheet(isPresented: $showKeyboard) {
                KeyboardSheetView()
                    .presentationDetents([.height(260)])
            }
        }
    }

    private var statusHeader: some View {
        HStack(spacing: 10) {
            Circle()
                .fill(statusColor)
                .frame(width: 10, height: 10)
            Text(tvClient.connectionState.title)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.secondary)
            Spacer()
            if !tvClient.connectionState.isConnected {
                Button("Подключить") {
                    tvClient.connect()
                }
                .font(.subheadline.weight(.semibold))
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 14))
    }

    private var statusColor: Color {
        switch tvClient.connectionState {
        case .connected: return .green
        case .connecting, .waitingForApproval: return .orange
        case .disconnected, .error: return .red
        }
    }

    private var topActionRow: some View {
        HStack(spacing: 16) {
            RemoteCircleButton(icon: "power", color: .red, size: 58) {
                tvClient.powerButtonTapped()
            }
            Spacer()
            Picker("Режим", selection: $navMode) {
                Image(systemName: "dpad.fill").tag(NavMode.dpad)
                Image(systemName: "hand.draw.fill").tag(NavMode.swipe)
                Image(systemName: "computermouse.fill").tag(NavMode.mouse)
            }
            .pickerStyle(.segmented)
            .frame(width: 150)
            Spacer()
            RemoteCircleButton(icon: "rectangle.portrait.and.arrow.right", label: "Source", size: 58) {
                tvClient.sendKey(.source)
            }
        }
    }

    private var navigationBlock: some View {
        VStack(spacing: 12) {
            HStack {
                RemotePillButton(title: "Menu", icon: "line.3.horizontal") { tvClient.sendKey(.menu) }
                Spacer()
                RemotePillButton(title: "Home", icon: "house.fill") { tvClient.sendKey(.home) }
                Spacer()
                RemotePillButton(title: "Info", icon: "info.circle") { tvClient.sendKey(.info) }
            }

            switch navMode {
            case .dpad:
                DPadView { key in
                    tvClient.sendKey(key)
                }
            case .swipe:
                TouchpadView { direction in
                    tvClient.sendKey(direction)
                } onTap: {
                    tvClient.sendKey(.enter)
                }
                .frame(height: 210)
            case .mouse:
                MouseTrackpadView()
            }

            HStack {
                RemotePillButton(title: "Назад", icon: "arrow.uturn.backward") { tvClient.sendKey(.return) }
                Spacer()
                RemotePillButton(title: "Гид", icon: "list.bullet.rectangle") { tvClient.sendKey(.guide) }
                Spacer()
                RemotePillButton(title: "Выход", icon: "xmark") { tvClient.sendKey(.exit) }
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 24))
    }

    private var volumeAndChannelRow: some View {
        HStack(spacing: 20) {
            // Volume Rocker
            VStack(spacing: 0) {
                Button { tvClient.sendKey(.volUp) } label: {
                    Image(systemName: "plus")
                        .font(.title2.bold())
                        .frame(maxWidth: .infinity, minHeight: 54)
                }
                Divider()
                Text("ГРОМКОСТЬ")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .padding(.vertical, 6)
                Divider()
                Button { tvClient.sendKey(.volDown) } label: {
                    Image(systemName: "minus")
                        .font(.title2.bold())
                        .frame(maxWidth: .infinity, minHeight: 54)
                }
            }
            .foregroundStyle(.primary)
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20))

            // Center Mute & Tools
            VStack(spacing: 14) {
                RemoteCircleButton(icon: "speaker.slash.fill", size: 54) {
                    tvClient.sendKey(.mute)
                }
                RemoteCircleButton(icon: "wrench.and.screwdriver.fill", size: 54) {
                    tvClient.sendKey(.tools)
                }
            }

            // Channel Rocker
            VStack(spacing: 0) {
                Button { tvClient.sendKey(.chUp) } label: {
                    Image(systemName: "chevron.up")
                        .font(.title2.bold())
                        .frame(maxWidth: .infinity, minHeight: 54)
                }
                Divider()
                Text("КАНАЛЫ")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .padding(.vertical, 6)
                Divider()
                Button { tvClient.sendKey(.chDown) } label: {
                    Image(systemName: "chevron.down")
                        .font(.title2.bold())
                        .frame(maxWidth: .infinity, minHeight: 54)
                }
            }
            .foregroundStyle(.primary)
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20))
        }
    }

    private var mediaControlsRow: some View {
        HStack(spacing: 12) {
            MediaIconButton(icon: "backward.fill") { tvClient.sendKey(.rewind) }
            MediaIconButton(icon: "play.fill") { tvClient.sendKey(.play) }
            MediaIconButton(icon: "pause.fill") { tvClient.sendKey(.pause) }
            MediaIconButton(icon: "stop.fill") { tvClient.sendKey(.stop) }
            MediaIconButton(icon: "forward.fill") { tvClient.sendKey(.fastForward) }
        }
        .padding(.vertical, 10)
        .padding(.horizontal, 12)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18))
    }

    private var colorButtonsRow: some View {
        HStack(spacing: 14) {
            ColorKeyButton(color: .red) { tvClient.sendKey(.red) }
            ColorKeyButton(color: .green) { tvClient.sendKey(.green) }
            ColorKeyButton(color: .yellow) { tvClient.sendKey(.yellow) }
            ColorKeyButton(color: .blue) { tvClient.sendKey(.blue) }
            Spacer()
            RemotePillButton(title: "Субтитры", icon: "captions.bubble") { tvClient.sendKey(.caption) }
        }
        .padding(.horizontal, 8)
    }
}

struct DPadView: View {
    let action: (TVKey) -> Void

    var body: some View {
        ZStack {
            Circle()
                .fill(Color(.tertiarySystemGroupedBackground))
                .frame(width: 210, height: 210)

            VStack {
                Button { action(.up) } label: {
                    Image(systemName: "chevron.up").font(.title2.bold()).frame(width: 70, height: 50)
                }
                Spacer()
                Button { action(.down) } label: {
                    Image(systemName: "chevron.down").font(.title2.bold()).frame(width: 70, height: 50)
                }
            }
            .frame(height: 196)

            HStack {
                Button { action(.left) } label: {
                    Image(systemName: "chevron.left").font(.title2.bold()).frame(width: 50, height: 70)
                }
                Spacer()
                Button { action(.right) } label: {
                    Image(systemName: "chevron.right").font(.title2.bold()).frame(width: 50, height: 70)
                }
            }
            .frame(width: 196)

            Button { action(.enter) } label: {
                Text("OK")
                    .font(.headline.bold())
                    .frame(width: 76, height: 76)
                    .background(Color.cyan.opacity(0.22), in: Circle())
                    .overlay(Circle().stroke(Color.cyan.opacity(0.6), lineWidth: 1.5))
            }
        }
        .foregroundStyle(.primary)
    }
}

struct TouchpadView: View {
    let onSwipe: (TVKey) -> Void
    let onTap: () -> Void

    var body: some View {
        RoundedRectangle(cornerRadius: 20)
            .fill(Color(.tertiarySystemGroupedBackground))
            .overlay(
                VStack(spacing: 6) {
                    Image(systemName: "hand.draw")
                        .font(.title2)
                        .foregroundStyle(.secondary)
                    Text("Свайпайте для навигации • Тап = OK")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            )
            .onTapGesture { onTap() }
            .gesture(
                DragGesture(minimumDistance: 28)
                    .onEnded { value in
                        let dx = value.translation.width
                        let dy = value.translation.height
                        if abs(dx) > abs(dy) {
                            onSwipe(dx > 0 ? .right : .left)
                        } else {
                            onSwipe(dy > 0 ? .down : .up)
                        }
                    }
            )
    }
}

struct RemoteCircleButton: View {
    let icon: String
    var label: String? = nil
    var color: Color = .primary
    var size: CGFloat = 54
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 2) {
                Image(systemName: icon)
                    .font(.title3.weight(.semibold))
                if let label {
                    Text(label)
                        .font(.system(size: 9, weight: .semibold))
                }
            }
            .foregroundStyle(color)
            .frame(width: size, height: size)
            .background(Color(.secondarySystemGroupedBackground), in: Circle())
        }
    }
}

struct RemotePillButton: View {
    let title: String
    let icon: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(.caption.weight(.semibold))
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Color(.tertiarySystemGroupedBackground), in: Capsule())
        }
        .foregroundStyle(.primary)
    }
}

struct MediaIconButton: View {
    let icon: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.body.weight(.semibold))
                .frame(maxWidth: .infinity, minHeight: 40)
        }
        .foregroundStyle(.primary)
    }
}

struct ColorKeyButton: View {
    let color: Color
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Circle()
                .fill(color)
                .frame(width: 24, height: 24)
                .overlay(Circle().stroke(.white.opacity(0.25), lineWidth: 1))
        }
    }
}


struct MouseTrackpadView: View {
    @Environment(SamsungTVClient.self) private var tvClient
    @State private var lastDragLocation: CGPoint?
    @State private var accumX: Double = 0
    @State private var accumY: Double = 0
    @State private var lastSendTime: Date = .distantPast

    var body: some View {
        @Bindable var client = tvClient

        VStack(spacing: 10) {
            RoundedRectangle(cornerRadius: 20)
                .fill(Color(.tertiarySystemGroupedBackground))
                .frame(height: 175)
                .overlay(
                    VStack(spacing: 6) {
                        Image(systemName: "cursorarrow.motionlines")
                            .font(.title2)
                            .foregroundStyle(.cyan)
                        Text("Двигайте пальцем для курсора • Тап = Клик")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                )
                .onTapGesture {
                    tvClient.mouseLeftClick()
                }
                .gesture(
                    DragGesture(minimumDistance: 1)
                        .onChanged { value in
                            if let prev = lastDragLocation {
                                let rawDX = Double(value.location.x - prev.x)
                                let rawDY = Double(value.location.y - prev.y)
                                accumX += rawDX * tvClient.mouseSensitivity * 1.4
                                accumY += rawDY * tvClient.mouseSensitivity * 1.4

                                let now = Date()
                                if now.timeIntervalSince(lastSendTime) >= 0.035 {
                                    let sendX = Int(accumX.rounded())
                                    let sendY = Int(accumY.rounded())
                                    if sendX != 0 || sendY != 0 {
                                        tvClient.moveMouse(dx: sendX, dy: sendY)
                                        accumX -= Double(sendX)
                                        accumY -= Double(sendY)
                                        lastSendTime = now
                                    }
                                }
                            }
                            lastDragLocation = value.location
                        }
                        .onEnded { _ in
                            lastDragLocation = nil
                            accumX = 0
                            accumY = 0
                        }
                )

            HStack(spacing: 10) {
                Button {
                    tvClient.mouseLeftClick()
                } label: {
                    Text("ЛКМ (Клик)")
                        .font(.caption.bold())
                        .frame(maxWidth: .infinity, minHeight: 34)
                        .background(Color.cyan.opacity(0.2), in: RoundedRectangle(cornerRadius: 10))
                }
                .foregroundStyle(.cyan)

                Button {
                    tvClient.mouseRightClick()
                } label: {
                    Text("ПКМ")
                        .font(.caption.bold())
                        .frame(width: 72, height: 34)
                        .background(Color(.tertiarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 10))
                }
                .foregroundStyle(.primary)
            }

            HStack(spacing: 8) {
                Image(systemName: "tortoise.fill")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                Slider(value: $client.mouseSensitivity, in: 0.2...2.2, step: 0.1)
                    .tint(.cyan)
                Image(systemName: "hare.fill")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                Text(String(format: "%.1fx", client.mouseSensitivity))
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.secondary)
                    .frame(width: 30, alignment: .trailing)
            }
            .padding(.horizontal, 4)
        }
    }
}
