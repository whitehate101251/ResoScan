import Foundation
import ActivityKit
import Combine   // 🔴 IMPORTANT

@MainActor
final class ScanSessionManager: ObservableObject {

    static let shared = ScanSessionManager()

    @Published var isScanning: Bool = false

    func startScan() {
        guard !isScanning else { return }
        isScanning = true

        print("🚀 Scan started")

        // Start Live Activity
        ScanLiveActivityManager.shared.start()
    }

    func stopScan() {
        guard isScanning else { return }
        isScanning = false

        print("🛑 Scan stopped")

        // Stop Live Activity
        ScanLiveActivityManager.shared.stop()
    }
}

