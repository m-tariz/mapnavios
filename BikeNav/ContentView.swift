import SwiftUI
import ReplayKit

extension Color {
    init(hex: UInt32) {
        self.init(red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255)
    }
}

// Holds the system broadcast picker so our own button can open it
final class PickerHolder {
    static let shared = PickerHolder()
    let picker = RPSystemBroadcastPickerView(frame: CGRect(x: 0, y: 0, width: 56, height: 56))
    private init() {
        picker.preferredExtension = (Bundle.main.bundleIdentifier ?? "com.tariz.bikenav") + ".upload"
        picker.showsMicrophoneButton = false
    }
    func start() {
        for v in picker.subviews {
            if let b = v as? UIButton { b.sendActions(for: .allTouchEvents) }
        }
    }
}

struct PickerHost: UIViewRepresentable {
    func makeUIView(context: Context) -> RPSystemBroadcastPickerView { PickerHolder.shared.picker }
    func updateUIView(_ uiView: RPSystemBroadcastPickerView, context: Context) {}
}

struct ContentView: View {
    private let ink = Color(hex: 0x1B2140)
    private let grey = Color(hex: 0x8A90A6)
    private let blue1 = Color(hex: 0x3EC7F5)
    private let blue2 = Color(hex: 0x4B5CF0)

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(hex: 0xEAEEFB), Color(hex: 0xF8F9FE)], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
            Circle()
                .fill(LinearGradient(colors: [Color(hex: 0x7FD8FF), blue2], startPoint: .topLeading, endPoint: .bottomTrailing))
                .frame(width: 260, height: 260)
                .offset(x: 140, y: -330)
            Circle()
                .fill(LinearGradient(colors: [Color(hex: 0xC9B8FF), Color(hex: 0x8FD3FF)], startPoint: .topLeading, endPoint: .bottomTrailing))
                .frame(width: 220, height: 220)
                .offset(x: -150, y: 350)
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    HStack {
                        Text("Dashboard").font(.system(size: 13)).foregroundColor(grey)
                        Spacer()
                        Text("MapNav").font(.system(size: 13, weight: .semibold)).foregroundColor(blue2)
                    }
                    VStack(alignment: .leading, spacing: 0) {
                        Text("HELLO,").font(.system(size: 30, weight: .bold)).foregroundColor(ink)
                        Text("TARIZ").font(.system(size: 30, weight: .bold)).foregroundColor(ink)
                    }
                    Text("Karizma XMR 210  ·  by Tariz").font(.system(size: 12)).foregroundColor(grey)

                    Button(action: { PickerHolder.shared.start() }) {
                        VStack(spacing: 8) {
                            Image(systemName: "map")
                                .font(.system(size: 34, weight: .light))
                            Text("Full map").font(.system(size: 18, weight: .semibold))
                            Text("Mirror this iPhone to the bike screen").font(.system(size: 12)).opacity(0.85)
                        }
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity, minHeight: 160)
                        .background(LinearGradient(colors: [blue1, blue2], startPoint: .topLeading, endPoint: .bottomTrailing))
                        .clipShape(RoundedRectangle(cornerRadius: 24))
                        .shadow(color: blue2.opacity(0.35), radius: 14, x: 0, y: 8)
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        step("1", "Turn on your hotspot (Maximize Compatibility) and power the bike screen.")
                        step("2", "Tap Full map, choose BikeNav, tap Start Broadcast.")
                        step("3", "Type the IP shown on the bike screen, tap Start.")
                        step("4", "Press Home and open Maps. Keep the iPhone screen on.")
                    }
                    .padding(16)
                    .background(Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: 20))

                    HStack(spacing: 12) {
                        PickerHost().frame(width: 56, height: 56)
                        Text("If the Full map button does nothing, tap this icon instead.")
                            .font(.system(size: 12)).foregroundColor(grey)
                    }
                    Text("iPhone has no turn-by-turn-with-screen-off mode: iOS does not let apps read Maps notifications.")
                        .font(.system(size: 11)).foregroundColor(grey)
                }
                .padding(22)
                .background(RoundedRectangle(cornerRadius: 32).fill(Color.white.opacity(0.78)))
                .padding(16)
            }
        }
    }

    private func step(_ n: String, _ text: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Text(n).font(.system(size: 12, weight: .bold)).foregroundColor(.white)
                .frame(width: 22, height: 22).background(Circle().fill(blue2))
            Text(text).font(.system(size: 13)).foregroundColor(ink)
        }
    }
}
