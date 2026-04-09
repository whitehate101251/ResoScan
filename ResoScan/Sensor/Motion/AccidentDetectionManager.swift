
import Foundation
import Combine
import CoreMotion

@MainActor
final class AccidentDetectionManager: ObservableObject {

    enum State {
        case normal
        case impact
        case alert
    }

    @Published var state: State = .normal
    @Published var impactDetected: Bool = false
    @Published var preImpactSample: MotionSample?
    @Published var postImpactSample: MotionSample?

    // Thresholds (tune later)
    private let accelSpikeThreshold: Double = 2.5   // in g
    private let gyroSpikeThreshold: Double = 4.0
    private let soundSpikeThreshold: Double = 0.8

    private var lastSample: MotionSample?
    private var cancellables = Set<AnyCancellable>()

    func reset() {
        state = .normal
        impactDetected = false
        preImpactSample = nil
        postImpactSample = nil
        lastSample = nil
    }

    func processSample(
        motion: MotionSample,
        soundIntensity: Double,
        vibration: Double
    ) {
        guard state == .normal else { return }

        if let prev = lastSample {
            let accelDelta = abs(magnitude(motion.accel) - magnitude(prev.accel))
            let gyroDelta = abs(magnitude(motion.gyro) - magnitude(prev.gyro))

            let accelG = magnitude(motion.accel) / 9.81

            let impact =
                accelG > accelSpikeThreshold ||
                accelDelta > 1.5 ||              // 👈 sudden accel change
                gyroDelta > gyroSpikeThreshold ||
                soundIntensity > soundSpikeThreshold ||
                vibration > 0.8

            if impact {
                state = .impact
                impactDetected = true
                preImpactSample = prev
                postImpactSample = motion

                // After short delay → alert state
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    self.state = .alert
                }
            }
        }

        lastSample = motion
    }

    private func magnitude(_ v: SIMD3<Double>) -> Double {
        sqrt(v.x * v.x + v.y * v.y + v.z * v.z)
    }
}
