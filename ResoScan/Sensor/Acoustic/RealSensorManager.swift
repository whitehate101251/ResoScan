import SwiftUI
import CoreMotion
import AVFoundation
import Combine

@MainActor
final class RealSensorManager: ObservableObject {

    @Published var vibrationStrength: Double = 0.0
    @Published var soundIntensity: Double = 0.0
    @Published var isRunning: Bool = false

    private let motionManager = CMMotionManager()
    private var audioRecorder: AVAudioRecorder?
    private var levelTimer: Timer?

    init() {
        setupAudio()
    }

    // MARK: - Audio Setup

    private func setupAudio() {
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.record, mode: .measurement, options: [])
            try session.setActive(true)
        } catch {
            print("Audio session error:", error)
        }

        let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatAppleLossless),
            AVSampleRateKey: 44100.0,
            AVNumberOfChannelsKey: 1,
            AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
        ]

        let url = FileManager.default.temporaryDirectory.appendingPathComponent("level.m4a")
        let recorder = try? AVAudioRecorder(url: url, settings: settings)
        recorder?.isMeteringEnabled = true
        recorder?.prepareToRecord()
        self.audioRecorder = recorder
    }

    // MARK: - Start / Stop

    func start() {
        guard !isRunning else { return }
        isRunning = true

        startMotion()
        startAudio()
    }

    func stop() {
        isRunning = false

        motionManager.stopAccelerometerUpdates()
        audioRecorder?.stop()
        levelTimer?.invalidate()
        levelTimer = nil
    }

    // MARK: - Motion (Vibration)

    private func startMotion() {
        guard motionManager.isAccelerometerAvailable else {
            print("Accelerometer not available")
            return
        }

        motionManager.accelerometerUpdateInterval = 1.0 / 60.0

        motionManager.startAccelerometerUpdates(to: .main) { [weak self] data, _ in
            guard let self = self, let data = data else { return }

            let mag = sqrt(
                data.acceleration.x * data.acceleration.x +
                data.acceleration.y * data.acceleration.y +
                data.acceleration.z * data.acceleration.z
            )

            // Remove gravity (~1g)
            let adjusted = abs(mag - 1.0)

            self.vibrationStrength = adjusted
        }
    }

    // MARK: - Audio (Sound)

    private func startAudio() {
        audioRecorder?.record()

        levelTimer = Timer.scheduledTimer(withTimeInterval: 1.0/60.0, repeats: true) { [weak self] _ in
            guard let self = self else { return }

            Task { @MainActor in
                guard let recorder = self.audioRecorder else { return }

                recorder.updateMeters()
                let peak = Double(recorder.peakPower(forChannel: 0)) // -160 ... 0
                let normalized = max(0.0, (peak + 160.0) / 160.0)

                self.soundIntensity = normalized
            }
        }
    }
}
