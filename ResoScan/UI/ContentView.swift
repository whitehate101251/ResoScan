import SwiftUI
import CoreMotion
import UIKit

enum AppMode {
    case normal
    case accident
    case roadQuality
}

struct ContentView: View {

    @StateObject private var emergencyLocationManager = EmergencyLocationManager()

    // MARK: - Road Quality
    @StateObject private var roadAnalyzer = RoadQualityAnalyzer()

    // MARK: - Emergency
    private let emergencyNumber = "9997176328"
    @State private var showAccidentAlert = false

    // MARK: - Managers
    @StateObject private var sensorManager = RealSensorManager()
    @StateObject private var accidentManager = AccidentDetectionManager()
    private let motionManager = CMMotionManager()

    // MARK: - UI State
    @State private var showMenu = false
    @State private var showDetails = false
    @State private var isScanning = false
    @State private var mode: AppMode = .normal

    @State private var scanTimer: Timer?
    @State private var scanProgress: Double = 0

    // Generic results
    @State private var materialResult: String = "--"
    @State private var structureResult: String = "--"
    @State private var confidenceResult: String = "--"

    // Live motion values
    @State private var accelMag: Double = 0.0
    @State private var gyroMag: Double = 0.0

    // MARK: - Road Quality UI
    private var roadQualityUI: some View {
        VStack(spacing: 20) {

            // Top Bar
            HStack {
                Button {
                    mode = .normal
                    roadAnalyzer.reset()
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "chevron.left")
                        Text("Back")
                    }
                    .foregroundStyle(.white)
                }

                Spacer()

                Text("Road Quality")
                    .foregroundStyle(.white)
                    .font(.headline)

                Spacer()
            }
            .padding()
            .background(.black.opacity(0.3))

            VStack(spacing: 16) {
                Text("Condition")
                    .font(.headline)
                    .foregroundStyle(.white)

                Text(roadAnalyzer.qualityLabel)
                    .font(.largeTitle.bold())
                    .foregroundStyle(
                        roadAnalyzer.qualityLabel == "Smooth" ? .green :
                        roadAnalyzer.qualityLabel == "Rough" ? .yellow : .red
                    )

                Text(roadAnalyzer.eventLabel)   // 👈 Bump / Pothole / Normal
                    .font(.title2.bold())
                    .foregroundStyle(.white)

                Text("Comfort Score")
                    .foregroundStyle(.white)

                Text("\(roadAnalyzer.comfortScore)/100")
                    .font(.system(size: 48, weight: .bold))
                    .foregroundStyle(.white)

                statRow(title: "RMS Vibration", value: roadAnalyzer.rmsAcceleration)

                Text("Spike Count: \(roadAnalyzer.spikeCount)")
                    .foregroundStyle(.white)
            }
            .padding()

            Spacer()
        }
    }

    // MARK: - Body
    var body: some View {
        NavigationStack {
            ZStack {
                LinearGradient(colors: [.black, .gray.opacity(0.4)],
                               startPoint: .top,
                               endPoint: .bottom)
                    .ignoresSafeArea()

                if mode == .accident {
                    VStack(spacing: 0) {
                        // Top Bar
                        HStack {
                            Button {
                                mode = .normal
                                accidentManager.reset()
                            } label: {
                                HStack(spacing: 6) {
                                    Image(systemName: "chevron.left")
                                    Text("Back")
                                }
                                .foregroundStyle(.white)
                            }

                            Spacer()

                            Text("Accident Detection")
                                .foregroundStyle(.white)
                                .font(.headline)

                            Spacer()
                        }
                        .padding()
                        .background(.black.opacity(0.3))

                        AccidentDetectionView(manager: accidentManager)
                    }

                } else if mode == .roadQuality {
                    roadQualityUI
                } else {
                    mainScanUI
                }
            }
            .navigationBarHidden(true)
            .sheet(isPresented: $showMenu) { menuSheet }
            .sheet(isPresented: $showDetails) {
                detailedAnalysisSheet
                    .onAppear { sensorManager.start() }
                    .onDisappear { sensorManager.stop() }
            }
            .sheet(isPresented: $showAccidentAlert) {
                AccidentAlertView(
                    onCancel: {
                        showAccidentAlert = false
                        accidentManager.reset()
                    },
                    onCallNow: {
                        showAccidentAlert = false
                        callEmergency(number: emergencyNumber)
                    }
                )
            }
            .onAppear {
                startMotionUpdates()
                emergencyLocationManager.requestLocation()
            }

            // ✅ FIX: Only trigger alert in accident mode
            .onChange(of: accidentManager.state) { _, newState in
                if mode == .accident && newState == .alert {
                    showAccidentAlert = true

                    // 📍 Get location and send SOS
                    if let loc = emergencyLocationManager.lastLocation {
                        sendSOS(
                            lat: loc.coordinate.latitude,
                            lon: loc.coordinate.longitude
                        )
                    } else {
                        print("❌ No location available yet")
                    }
                }
            }
        }
    }

    // MARK: - Main UI
    private var mainScanUI: some View {
        VStack(spacing: 20) {

            HStack {
                Text("ResoScan")
                    .font(.largeTitle.bold())
                    .foregroundStyle(.white)

                Spacer()

                Button {
                    showMenu = true
                } label: {
                    Image(systemName: "waveform")
                        .font(.title2)
                        .foregroundStyle(.white)
                }
            }
            .padding(.horizontal)

            VStack(spacing: 12) {
                Text("Scan Surface").font(.headline)

                Image(systemName: "waveform.circle.fill")
                    .font(.system(size: 64))
                    .foregroundStyle(.blue)
                    .symbolEffect(.pulse, value: isScanning)

                Button {
                    startScan()
                } label: {
                    Text(isScanning ? "Scanning..." : "Start Scan")
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(.blue)
                        .foregroundStyle(.white)
                        .clipShape(Capsule())
                }
                .disabled(isScanning)

                if isScanning {
                    ProgressView(value: scanProgress, total: 5)
                }
            }
            .padding()
            .background(.ultraThinMaterial)
            .clipShape(RoundedRectangle(cornerRadius: 24))
            .padding(.horizontal)

            VStack(alignment: .leading, spacing: 12) {
                Text("Scan Result").font(.headline)
                HStack {
                    resultItem(title: "Material", value: materialResult)
                    Spacer()
                    resultItem(title: "Structure", value: structureResult)
                    Spacer()
                    resultItem(title: "Confidence", value: confidenceResult)
                }
            }
            .padding()
            .background(.ultraThinMaterial)
            .clipShape(RoundedRectangle(cornerRadius: 24))
            .padding(.horizontal)

            Button {
                showDetails = true
            } label: {
                Text("Detailed Analysis")
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(.white.opacity(0.15))
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
            }
            .padding(.horizontal)

            Spacer()
        }
    }

    // MARK: - Menu
    private var menuSheet: some View {
        VStack(spacing: 20) {
            Text("Modes").font(.title2.bold())

            Button("Accident Detection") {
                mode = .accident
                accidentManager.reset()
                showMenu = false
            }

            Button("Pothole / Road Quality Analyzer") {
                mode = .roadQuality
                roadAnalyzer.reset()
                showMenu = false
            }

            Button("Material Detector") {
                mode = .normal
                showMenu = false
            }

            Spacer()

            Button("Close") {
                showMenu = false
            }
        }
        .padding()
        .presentationDetents([.medium])
    }

    // MARK: - Detailed Analysis
    private var detailedAnalysisSheet: some View {
        VStack(spacing: 16) {
            Text("Detailed Analysis").font(.title2.bold())

            statRow(title: "Sound Intensity", value: sensorManager.soundIntensity)
            statRow(title: "Vibration Strength", value: sensorManager.vibrationStrength)
            statRow(title: "Accel |a|", value: accelMag)
            statRow(title: "Gyro |ω|", value: gyroMag)

            Spacer()

            Button("Close") {
                showDetails = false
            }
        }
        .padding()
    }

    // MARK: - Helpers
    private func resultItem(title: String, value: String) -> some View {
        VStack(alignment: .leading) {
            Text(title).font(.caption).foregroundStyle(.secondary)
            Text(value).font(.headline)
        }
    }

    private func statRow(title: String, value: Double) -> some View {
        HStack {
            Text(title)
            Spacer()
            Text(String(format: "%.3f", value))
                .monospacedDigit()
        }
        .padding()
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    // MARK: - Scan Logic
    private func startScan() {
        isScanning = true
        scanProgress = 0
        sensorManager.start()

        scanTimer?.invalidate()
        scanTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { timer in
            scanProgress += 1
            if scanProgress >= 5 {
                timer.invalidate()
                finishScan()
            }
        }
    }

    private func finishScan() {
        isScanning = false
        sensorManager.stop()

        let materials = ["Metal", "Wood", "Concrete", "Plastic"]
        let structures = ["Solid", "Hollow", "Layered"]
        let confidences = ["Low", "Medium", "High"]

        materialResult = materials.randomElement()!
        structureResult = structures.randomElement()!
        confidenceResult = confidences.randomElement()!
    }

    // MARK: - Motion Updates
    private func startMotionUpdates() {
        guard motionManager.isDeviceMotionAvailable else { return }

        motionManager.deviceMotionUpdateInterval = 1.0 / 60.0
        motionManager.startDeviceMotionUpdates(to: .main) { motion, _ in
            guard let motion else { return }

            let a = motion.userAcceleration
            accelMag = sqrt(a.x*a.x + a.y*a.y + a.z*a.z)

            let r = motion.rotationRate
            gyroMag = sqrt(r.x*r.x + r.y*r.y + r.z*r.z)

            // ✅ Road quality feed
            if mode == .roadQuality {
                roadAnalyzer.process(
                    accelZ: a.z,
                    accelMagnitude: accelMag
                )
            }

            let sample = MotionSample(
                timestamp: motion.timestamp,
                accel: SIMD3(a.x, a.y, a.z),
                gyro: SIMD3(r.x, r.y, r.z)
            )

            // ✅ Accident feed only in accident mode
            if mode == .accident {
                accidentManager.processSample(
                    motion: sample,
                    soundIntensity: sensorManager.soundIntensity,
                    vibration: sensorManager.vibrationStrength
                )
            }
        }
    }
}

// MARK: - Emergency Call Helper
func callEmergency(number: String) {
    let cleaned = number.replacingOccurrences(of: " ", with: "")
    if let url = URL(string: "tel://\(cleaned)"),
       UIApplication.shared.canOpenURL(url) {
        UIApplication.shared.open(url)
    }
}
// MARK: - Send SOS to Backend (Twilio)

func sendSOS(lat: Double, lon: Double) {
    guard let url = URL(string: "http://10.21.160.171:3000/send-sos") else {
        print("❌ Invalid URL")
        return
    }                

    var request = URLRequest(url: url)
    request.httpMethod = "POST"
    request.setValue("application/json", forHTTPHeaderField: "Content-Type")

    let body: [String: Any] = [
        "lat": lat,
        "lon": lon
    ]

    request.httpBody = try? JSONSerialization.data(withJSONObject: body)

    URLSession.shared.dataTask(with: request) { data, response, error in
        if let error = error {
            print("❌ SOS error:", error)
            return
        }
        print("✅ SOS sent successfully")
    }.resume()
}

// MARK: - Accident Alert View

struct AccidentAlertView: View {
    let onCancel: () -> Void
    let onCallNow: () -> Void

    @State private var countdown: Int = 10
    @State private var timer: Timer?

    var body: some View {
        VStack(spacing: 24) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 64))
                .foregroundColor(.red)

            Text("Accident Detected")
                .font(.largeTitle.bold())

            Text("Calling emergency contact in \(countdown) seconds…")
                .font(.headline)
                .foregroundColor(.secondary)

            HStack(spacing: 20) {
                Button {
                    timer?.invalidate()
                    onCancel()
                } label: {
                    Text("I'm OK")
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.green)
                        .foregroundColor(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                }

                Button {
                    timer?.invalidate()
                    onCallNow()
                } label: {
                    Text("Call Now")
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.red)
                        .foregroundColor(.white)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                }
            }
        }
        .padding()
        .onAppear {
            timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { t in
                if countdown > 0 {
                    countdown -= 1
                } else {
                    t.invalidate()
                    onCallNow()
                }
            }
        }
        .onDisappear {
            timer?.invalidate()
        }
    }
}






























