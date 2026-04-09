import Foundation
import Combine
import simd

@MainActor
final class RoadQualityAnalyzer: ObservableObject {

    // What happened: Normal / Bump / Pothole
    @Published var eventLabel: String = "Normal"

    // Stats
    @Published var rmsAcceleration: Double = 0
    @Published var spikeCount: Int = 0
    @Published var comfortScore: Int = 100
    @Published var qualityLabel: String = "Smooth"

    private var window: [Double] = []
    private let windowSize = 120   // ~2 seconds at 60Hz

    func reset() {
        window.removeAll()
        spikeCount = 0
        rmsAcceleration = 0
        comfortScore = 100
        qualityLabel = "Smooth"
        eventLabel = "Normal"
    }

    /// Call this every frame with:
    /// - accelZ: z-axis acceleration (for direction)
    /// - accelMagnitude: |a| magnitude
    func process(accelZ: Double, accelMagnitude: Double) {
        window.append(accelMagnitude)

        if window.count > windowSize {
            window.removeFirst()
        }

        guard window.count > 5 else { return }

        // -------- RMS --------
        let meanSq = window.map { $0 * $0 }.reduce(0, +) / Double(window.count)
        rmsAcceleration = sqrt(meanSq)

        // -------- Spike Detection --------
        let prev = window[window.count - 2]
        let delta = accelMagnitude - prev

        // Threshold for sudden impact
        let spikeThreshold = 0.8

        if abs(delta) > spikeThreshold {
            spikeCount += 1

            if delta > 0 {
                eventLabel = "Bump Detected"
            } else {
                eventLabel = "Pothole Detected"
            }
        } else {
            eventLabel = "Normal"
        }

        // -------- Comfort Score --------
        // Map RMS to roughness
        let roughness = min(1.0, rmsAcceleration / 2.0)
        comfortScore = max(0, Int(100 - roughness * 100))

        // -------- Quality Label --------
        if comfortScore > 70 {
            qualityLabel = "Smooth"
        } else if comfortScore > 40 {
            qualityLabel = "Rough"
        } else {
            qualityLabel = "Very Rough"
        }
    }
}
