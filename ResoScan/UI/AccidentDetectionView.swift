import SwiftUI

struct AccidentDetectionView: View {

    @ObservedObject var manager: AccidentDetectionManager

    var body: some View {
        VStack(spacing: 20) {

            if manager.state == .normal {
                Text("Monitoring for accidents…")
                    .font(.title2)
                    .foregroundStyle(.secondary)
            }

            if manager.state == .impact {
                Text("⚠️ Impact Detected")
                    .font(.title.bold())
                    .foregroundStyle(.orange)
            }

            if manager.state == .alert {
                Text("🚨 Accident Detected")
                    .font(.largeTitle.bold())
                    .foregroundStyle(.red)

                VStack(alignment: .leading, spacing: 12) {
                    if let pre = manager.preImpactSample {
                        Text("Before Impact:")
                        Text("Accel: \(format(pre.accel))")
                        Text("Gyro: \(format(pre.gyro))")
                    }

                    if let post = manager.postImpactSample {
                        Divider()
                        Text("After Impact:")
                        Text("Accel: \(format(post.accel))")
                        Text("Gyro: \(format(post.gyro))")
                    }
                }
                .font(.footnote)
                .padding()
                .background(.ultraThinMaterial)
                .clipShape(RoundedRectangle(cornerRadius: 16))

                HStack(spacing: 20) {
                    Button("I'm Okay") {
                        manager.reset()
                    }
                    .buttonStyle(.borderedProminent)

                    Button("Send SOS") {
                        // Later: hook real SOS
                        print("🚨 SOS SENT")
                    }
                    .buttonStyle(.bordered)
                    .tint(.red)
                }
            }

            Spacer()
        }
        .padding()
        .navigationTitle("Accident Detection")
    }

    private func format(_ v: SIMD3<Double>) -> String {
        String(format: "x: %.2f  y: %.2f  z: %.2f", v.x, v.y, v.z)
    }
}

