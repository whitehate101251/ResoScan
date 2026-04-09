//
//  BumpMotionRecorder.swift .swift
//  ResoScan
//
//  Created by KIET50 on 04/02/26.
//
import Foundation
import CoreMotion

public struct MotionSample {
    public let timestamp: TimeInterval
    public let accel: SIMD3<Double>
    public let gyro: SIMD3<Double>
}

public final class BumpMotionRecorder {

    public struct Config {
        public let updateFrequency: Double
        public let minBumpG: Double
        public let maxBumpG: Double
        public let postImpactDuration: TimeInterval
        public let removeGravity: Bool

        public init(
            updateFrequency: Double = 200,
            minBumpG: Double = 0.2,
            maxBumpG: Double = 0.6,
            postImpactDuration: TimeInterval = 3.0,
            removeGravity: Bool = true
        ) {
            self.updateFrequency = updateFrequency
            self.minBumpG = minBumpG
            self.maxBumpG = maxBumpG
            self.postImpactDuration = postImpactDuration
            self.removeGravity = removeGravity
        }
    }

    public private(set) var isRecording = false
    public private(set) var recordedSamples: [MotionSample] = []

    public var onBumpDetected: (() -> Void)?
    public var onRecordingFinished: (([MotionSample]) -> Void)?
    public var onSample: ((MotionSample) -> Void)?

    private let motionManager = CMMotionManager()
    private let queue = OperationQueue()
    private let config: Config

    private var recordingStartTime: TimeInterval?
    private var referenceTime: TimeInterval?

    private let g = 9.81

    public init(config: Config = Config()) {
        self.config = config
        queue.qualityOfService = .userInitiated
    }

    public func startMonitoring() {
        guard motionManager.isDeviceMotionAvailable else {
            print("Device Motion not available")
            return
        }

        motionManager.deviceMotionUpdateInterval = 1.0 / config.updateFrequency

        motionManager.startDeviceMotionUpdates(
            using: .xArbitraryZVertical,
            to: queue
        ) { [weak self] motion, _ in
            guard let self = self, let motion = motion else { return }
            self.processMotion(motion)
        }
    }

    public func stopMonitoring() {
        motionManager.stopDeviceMotionUpdates()
        reset()
    }
    private func processMotion(_ motion: CMDeviceMotion) {
        let timestamp = motion.timestamp

        let accel: SIMD3<Double>
        if config.removeGravity {
            let a = motion.userAcceleration
            accel = SIMD3(a.x, a.y, a.z) * g
        } else {
            let ua = motion.userAcceleration
            let gr = motion.gravity
            accel = SIMD3(
                (ua.x + gr.x) * g,
                (ua.y + gr.y) * g,
                (ua.z + gr.z) * g
            )
        }

        let r = motion.rotationRate
        let gyro = SIMD3(r.x, r.y, r.z)

        // 🔴 ALWAYS send live sample to UI (for graph)
        let liveSample = MotionSample(
            timestamp: timestamp,
            accel: accel,
            gyro: gyro
        )
        onSample?(liveSample)

        let magnitudeG = accel.length / g

        if !isRecording {
            detectBump(magnitudeG: magnitudeG, timestamp: timestamp)
        }

        if isRecording {
            recordSample(timestamp: timestamp, accel: accel, gyro: gyro)
        }
    }

    

    private func detectBump(magnitudeG: Double, timestamp: TimeInterval) {
        guard magnitudeG >= config.minBumpG,
              magnitudeG <= config.maxBumpG else { return }

        isRecording = true
        recordedSamples.removeAll()
        referenceTime = timestamp
        recordingStartTime = timestamp

        onBumpDetected?()
    }

    private func recordSample(
        timestamp: TimeInterval,
        accel: SIMD3<Double>,
        gyro: SIMD3<Double>
    ) {
        guard let start = recordingStartTime,
              let ref = referenceTime else { return }

        let sample = MotionSample(
            timestamp: timestamp - ref,
            accel: accel,
            gyro: gyro
        )

        recordedSamples.append(sample)
        onSample?(sample)

        if timestamp - start >= config.postImpactDuration {
            finishRecording()
        }
    }

    private func finishRecording() {
        isRecording = false
        onRecordingFinished?(recordedSamples)
    }

    private func reset() {
        isRecording = false
        recordedSamples.removeAll()
        referenceTime = nil
        recordingStartTime = nil
    }
}

private extension SIMD3 where Scalar == Double {
    var length: Double {
        sqrt(x * x + y * y + z * z)
    }
}
