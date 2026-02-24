
import Foundation

actor APIThrottler {
    private var lastRequestTime: Date?
    private let minimumInterval: TimeInterval

    init(minimumInterval: TimeInterval) {
        self.minimumInterval = minimumInterval
    }

    func throttle() async {
        let now = Date()
        if let last = lastRequestTime {
            let elapsed = now.timeIntervalSince(last)
            if elapsed < minimumInterval {
                let delay = UInt64((minimumInterval - elapsed) * 1_000_000_000)
                try? await Task.sleep(nanoseconds: delay)
            }
        }
        lastRequestTime = Date()
    }
}
