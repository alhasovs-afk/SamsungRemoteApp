import SwiftUI

struct NumpadSheetView: View {
    @Environment(SamsungTVClient.self) private var tvClient
    @Environment(\.dismiss) private var dismiss

    private let rows: [[(String, TVKey)]] = [
        [("1", .num1), ("2", .num2), ("3", .num3)],
        [("4", .num4), ("5", .num5), ("6", .num6)],
        [("7", .num7), ("8", .num8), ("9", .num9)],
        [("PRE-CH", .preCh), ("0", .num0), ("СПИСОК", .chList)]
    ]

    var body: some View {
        NavigationStack {
            VStack(spacing: 12) {
                ForEach(0..<rows.count, id: \.self) { r in
                    HStack(spacing: 12) {
                        ForEach(rows[r], id: \.0) { label, key in
                            Button {
                                tvClient.sendKey(key)
                            } label: {
                                Text(label)
                                    .font(label.count > 1 ? .caption.bold() : .title2.bold())
                                    .frame(maxWidth: .infinity, minHeight: 54)
                                    .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14))
                            }
                            .foregroundStyle(.primary)
                        }
                    }
                }
            }
            .padding(20)
            .navigationTitle("Цифры и каналы")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Готово") { dismiss() }
                }
            }
        }
    }
}

struct KeyboardSheetView: View {
    @Environment(SamsungTVClient.self) private var tvClient
    @Environment(\.dismiss) private var dismiss
    @State private var text = ""
    @FocusState private var isFocused: Bool

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                Text("Откройте поле поиска на ТВ, введите текст здесь и нажмите «Отправить».")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)

                TextField("Текст для ввода на ТВ...", text: $text)
                    .textFieldStyle(.roundedBorder)
                    .focused($isFocused)
                    .submitLabel(.send)
                    .onSubmit {
                        sendAndClose()
                    }

                Button("Отправить на ТВ") {
                    sendAndClose()
                }
                .buttonStyle(.borderedProminent)
                .disabled(text.isEmpty)
            }
            .padding(20)
            .navigationTitle("Клавиатура ТВ")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Закрыть") { dismiss() }
                }
            }
            .onAppear { isFocused = true }
        }
    }

    private func sendAndClose() {
        tvClient.sendText(text)
        text = ""
        dismiss()
    }
}
