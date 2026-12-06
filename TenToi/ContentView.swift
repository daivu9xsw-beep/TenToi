import SwiftUI

struct ContentView: View {
    @State private var game = GameModel()
    @AppStorage("highScore") private var highScore: Int = 0
    @Environment(\.scenePhase) private var scenePhase
    @State private var canRestart = true

    var body: some View {
        ZStack {
            background
                .ignoresSafeArea()
                .animation(.easeInOut(duration: 0.25), value: game.boss)
                .animation(.easeInOut(duration: 0.25), value: game.phase)

            VStack(spacing: 24) {
                header
                Spacer(minLength: 0)
                bossView
                Spacer(minLength: 0)
                progressSection
                actionButton
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 16)
        }
        .foregroundStyle(.white)
        .fontDesign(.rounded)
        .sensoryFeedback(.error, trigger: game.lossCount)
        .onChange(of: game.lossCount) {
            // Chặn chạm nhầm "Chơi lại" ngay sau khi thua.
            canRestart = false
            Task {
                try? await Task.sleep(for: .seconds(0.8))
                canRestart = true
            }
        }
        .onChange(of: game.score) { _, newValue in
            if newValue > highScore { highScore = newValue }
        }
        .onChange(of: scenePhase) { _, newPhase in
            // Rời app khi đang chơi thì tạm dừng bằng cách quay về màn chờ.
            if newPhase != .active, game.phase == .playing {
                game.stop()
                game = GameModel()
            }
        }
    }

    // MARK: - Các phần giao diện

    private var header: some View {
        VStack(spacing: 8) {
            Text("Trốn Sếp")
                .font(.system(size: 44, weight: .heavy))
            HStack(spacing: 12) {
                statBox(title: "Điểm", value: game.score)
                statBox(title: "Cấp", value: game.level)
                statBox(title: "Kỷ lục", value: highScore)
            }
        }
    }

    private func statBox(title: String, value: Int) -> some View {
        VStack(spacing: 2) {
            Text(title)
                .font(.system(size: 15, weight: .semibold))
                .opacity(0.8)
            Text("\(value)")
                .font(.system(size: 30, weight: .bold))
                .monospacedDigit()
                .contentTransition(.numericText())
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(.white.opacity(0.15), in: RoundedRectangle(cornerRadius: 16))
    }

    private var bossView: some View {
        VStack(spacing: 12) {
            Text(bossEmoji)
                .font(.system(size: 130))
                .scaleEffect(game.boss == .watching && game.phase == .playing ? 1.15 : 1.0)
                .animation(.spring(duration: 0.25), value: game.boss)
            Text(statusText)
                .font(.system(size: 28, weight: .bold))
                .multilineTextAlignment(.center)
                .minimumScaleFactor(0.6)
        }
    }

    private var progressSection: some View {
        VStack(spacing: 8) {
            HStack {
                Text("Tiến độ")
                Spacer()
                Text("\(game.progress)%")
                    .monospacedDigit()
            }
            .font(.system(size: 22, weight: .bold))

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(.white.opacity(0.25))
                    Capsule()
                        .fill(.white)
                        .frame(width: geo.size.width * CGFloat(game.progress) / 100)
                        .animation(.easeOut(duration: 0.1), value: game.progress)
                }
            }
            .frame(height: 22)
        }
    }

    @ViewBuilder
    private var actionButton: some View {
        if game.phase == .over {
            Button {
                game.start()
            } label: {
                Text("Chơi lại")
                    .font(.system(size: 36, weight: .heavy))
                    .frame(maxWidth: .infinity, minHeight: 140)
            }
            .buttonStyle(BigButtonStyle(color: .white, textColor: .red))
            .disabled(!canRestart)
            .opacity(canRestart ? 1 : 0.6)
        } else {
            Button {
                game.work()
            } label: {
                Text("Làm việc")
                    .font(.system(size: 40, weight: .heavy))
                    .frame(maxWidth: .infinity, minHeight: 140)
            }
            .buttonStyle(BigButtonStyle(color: .white, textColor: buttonTextColor))
        }
    }

    // MARK: - Trạng thái

    private var background: LinearGradient {
        let colors: [Color]
        switch (game.phase, game.boss) {
        case (.over, _):
            colors = [Color(red: 0.55, green: 0.05, blue: 0.1), Color(red: 0.3, green: 0.0, blue: 0.05)]
        case (.playing, .warning):
            colors = [Color(red: 1.0, green: 0.6, blue: 0.0), Color(red: 0.9, green: 0.35, blue: 0.0)]
        case (.playing, .watching):
            colors = [Color(red: 0.95, green: 0.15, blue: 0.2), Color(red: 0.7, green: 0.0, blue: 0.1)]
        default:
            colors = [Color(red: 0.1, green: 0.55, blue: 0.45), Color(red: 0.05, green: 0.3, blue: 0.45)]
        }
        return LinearGradient(colors: colors, startPoint: .top, endPoint: .bottom)
    }

    private var buttonTextColor: Color {
        switch game.boss {
        case .away: return Color(red: 0.05, green: 0.4, blue: 0.4)
        case .warning: return .orange
        case .watching: return .red
        }
    }

    private var bossEmoji: String {
        switch (game.phase, game.boss) {
        case (.ready, _): return "🧑‍💻"
        case (.over, _): return "🤬"
        case (.playing, .away): return "🚶"
        case (.playing, .warning): return "👀"
        case (.playing, .watching): return "😠"
        }
    }

    private var statusText: String {
        switch (game.phase, game.boss) {
        case (.ready, _):
            return "Chạm \"Làm việc\" để bắt đầu.\nĐừng chạm khi sếp đang nhìn!"
        case (.over, _):
            return "Bị sếp bắt rồi!\nĐiểm: \(game.score)"
        case (.playing, .away):
            return "Sếp đi vắng, làm nhanh lên!"
        case (.playing, .warning):
            return "Sếp sắp quay lại!"
        case (.playing, .watching):
            return "SẾP ĐANG NHÌN!\nĐừng chạm!"
        }
    }
}

struct BigButtonStyle: ButtonStyle {
    var color: Color
    var textColor: Color

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(textColor)
            .background(color, in: RoundedRectangle(cornerRadius: 32))
            .shadow(color: .black.opacity(0.25), radius: 10, y: 6)
            .scaleEffect(configuration.isPressed ? 0.96 : 1.0)
            .animation(.spring(duration: 0.15), value: configuration.isPressed)
    }
}

#Preview {
    ContentView()
}
