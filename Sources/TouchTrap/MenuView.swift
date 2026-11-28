import SwiftUI

private let danger = [Color(red: 1.0, green: 0.42, blue: 0.24), Color(red: 0.89, green: 0.16, blue: 0.27)]

struct MenuView: View {
    @ObservedObject var trap: Trap
    var onQuit: () -> Void
    @State private var pulse = false
    private let icon = TrapIcon.image(size: 128)

    var body: some View {
        VStack(spacing: 0) {
            header
            VStack(spacing: 14) {
                mainButton
                soundRow
                Text(trap.hasMotionSensor
                     ? "Once armed, the sound plays when anyone touches the MacBook — even the lightest touch on its body, or the keyboard or trackpad. Each new touch starts the sound again."
                     : "Once armed, the sound plays when anyone uses the keyboard, trackpad or mouse. Each new touch starts the sound again.")
                    .font(.system(size: 11, design: .rounded))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(14)
            Divider().opacity(0.5)
            HStack {
                Text("TouchTrap 1.0")
                    .font(.system(size: 11, design: .rounded))
                    .foregroundStyle(.tertiary)
                Spacer()
                Button(action: onQuit) {
                    HStack(spacing: 4) {
                        Image(systemName: "power")
                        Text("Quit")
                    }
                    .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 10).padding(.vertical, 5)
                    .background(Capsule().fill(Color.primary.opacity(0.06)))
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 14).padding(.vertical, 10)
        }
        .frame(width: 300)
        .onAppear { pulse = true }
    }

    private var statusText: String {
        switch trap.state {
        case .off: return "Off — your Mac is unguarded"
        case .arming(let n): return "Arming in \(n)… step away!"
        case .armed: return "Armed — hands off!"
        case .ringing: return "Caught someone! 🚨"
        }
    }

    private var header: some View {
        HStack(spacing: 12) {
            Image(nsImage: icon).resizable().frame(width: 44, height: 44)
            VStack(alignment: .leading, spacing: 3) {
                Text("TouchTrap")
                    .font(.system(size: 18, weight: .heavy, design: .rounded))
                HStack(spacing: 6) {
                    Circle()
                        .fill(trap.isActive ? Color.red : Color.secondary.opacity(0.5))
                        .frame(width: 7, height: 7)
                        .scaleEffect(trap.isActive && pulse ? 1.4 : 1)
                        .animation(trap.isActive ? .easeInOut(duration: 0.7).repeatForever(autoreverses: true) : .default, value: pulse)
                    Text(statusText)
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
        }
        .padding(14)
        .background(LinearGradient(colors: danger.map { $0.opacity(trap.isActive ? 0.18 : 0.08) },
                                   startPoint: .topLeading, endPoint: .bottomTrailing))
    }

    private var mainButton: some View {
        Button {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.7)) { trap.toggle() }
        } label: {
            HStack(spacing: 8) {
                Image(systemName: trap.isActive ? "stop.fill" : "hand.raised.fill")
                Text(trap.isActive ? "Stop" : "Start")
            }
            .font(.system(size: 15, weight: .bold, design: .rounded))
            .foregroundStyle(trap.isActive ? Color.primary : Color.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 11)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(trap.isActive ? AnyShapeStyle(Color.primary.opacity(0.08))
                                        : AnyShapeStyle(LinearGradient(colors: danger, startPoint: .leading, endPoint: .trailing)))
            )
            .shadow(color: trap.isActive ? .clear : danger[1].opacity(0.35), radius: 8, y: 3)
            .contentShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
        .keyboardShortcut(.defaultAction)
    }

    private var soundRow: some View {
        HStack(spacing: 10) {
            Image(systemName: "music.note")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 28, height: 28)
                .background(RoundedRectangle(cornerRadius: 7).fill(LinearGradient(colors: danger, startPoint: .top, endPoint: .bottom)))
            VStack(alignment: .leading, spacing: 1) {
                Text("Sound")
                    .font(.system(size: 10.5, weight: .medium, design: .rounded))
                    .foregroundStyle(.secondary)
                Text(trap.soundName)
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
            Spacer(minLength: 4)
            Button { trap.togglePreview() } label: {
                Image(systemName: trap.previewing ? "stop.circle.fill" : "play.circle.fill")
                    .font(.system(size: 20))
                    .foregroundStyle(trap.isActive ? Color.secondary.opacity(0.4) : danger[1])
            }
            .buttonStyle(.plain)
            .disabled(trap.isActive)
            .help("Preview the sound")
            Button("Choose…") { trap.chooseSound() }
                .controlSize(.small)
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color.primary.opacity(0.05)))
    }
}
