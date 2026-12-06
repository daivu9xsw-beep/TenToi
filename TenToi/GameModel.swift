import Foundation
import Observation

@MainActor
@Observable
final class GameModel {
    enum Phase { case ready, playing, over }
    enum Boss { case away, warning, watching }

    private(set) var phase: Phase = .ready
    private(set) var boss: Boss = .away
    private(set) var progress: Int = 0      // 0...100 (%)
    private(set) var score: Int = 0         // số lần làm đầy thanh
    var level: Int { score + 1 }

    /// Đổi mỗi lần thua, dùng để kích hoạt rung.
    private(set) var lossCount: Int = 0

    private var bossTask: Task<Void, Never>?

    /// Hệ số thời gian: cấp càng cao sếp quay lại càng nhanh.
    private var speedFactor: Double {
        max(0.3, pow(0.85, Double(level - 1)))
    }

    func start() {
        bossTask?.cancel()
        progress = 0
        score = 0
        boss = .away
        phase = .playing
        runBossLoop()
    }

    func work() {
        switch phase {
        case .ready:
            start()
            addProgress()
        case .playing:
            if boss == .watching {
                lose()
            } else {
                addProgress()
            }
        case .over:
            break
        }
    }

    func stop() {
        bossTask?.cancel()
        bossTask = nil
    }

    private func addProgress() {
        progress += 1
        if progress >= 100 {
            progress = 0
            score += 1
        }
    }

    private func lose() {
        stop()
        phase = .over
        lossCount += 1
    }

    private func runBossLoop() {
        bossTask = Task { [weak self] in
            while !Task.isCancelled {
                guard let self else { return }
                let factor = self.speedFactor

                // Sếp quay lại ngẫu nhiên sau 2–5 giây (nhanh dần theo cấp).
                let awayTime = Double.random(in: 2.0...5.0) * factor
                guard await Self.sleep(awayTime) else { return }
                self.boss = .warning

                // Cảnh báo 0.5 giây.
                guard await Self.sleep(0.5) else { return }
                self.boss = .watching

                // Sếp nhìn một lúc rồi quay đi.
                let watchTime = Double.random(in: 1.0...2.0)
                guard await Self.sleep(watchTime) else { return }
                self.boss = .away
            }
        }
    }

    /// Trả về false nếu task bị huỷ.
    private static func sleep(_ seconds: Double) async -> Bool {
        do {
            try await Task.sleep(for: .seconds(seconds))
            return true
        } catch {
            return false
        }
    }
}
