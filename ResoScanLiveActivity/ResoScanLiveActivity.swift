import WidgetKit
import SwiftUI
import ActivityKit

struct ResoScanLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: ScanActivityAttributes.self) { context in
            // Lock Screen UI
            VStack(spacing: 8) {
                Text("🟢 ResoScan")
                    .font(.headline)

                Text(context.state.status)
                    .font(.title2)
                    .bold()
            }
            .padding()
            .foregroundColor(.white)
            .background(Color.black.opacity(0.8))
        } dynamicIsland: { context in
            DynamicIsland {
                // Expanded
                DynamicIslandExpandedRegion(.center) {
                    VStack {
                        Text("ResoScan")
                            .font(.headline)
                        Text(context.state.status)
                            .bold()
                    }
                }
            } compactLeading: {
                Text("🟢")
            } compactTrailing: {
                Text("Scan")
            } minimal: {
                Text("🟢")
            }
        }
    }
}
