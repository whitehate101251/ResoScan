import ActivityKit

final class ScanLiveActivityManager {
    static let shared = ScanLiveActivityManager()
    private var activity: Activity<ScanActivityAttributes>?

    func start() {
        print("🚀 Live Activity START called")

        let attributes = ScanActivityAttributes(scanName: "Surface Scan")
        let state = ScanActivityAttributes.ContentState(status: "Analyzing surface")

        do {
            activity = try Activity.request(
                attributes: attributes,
                content: .init(state: state, staleDate: nil)
            )
            print("✅ Live Activity requested successfully")
        } catch {
            print("❌ Live Activity error:", error)
        }
    }


    func stop() {
        Task {
            await activity?.end(
                .init(
                    state: ScanActivityAttributes.ContentState(status: "Completed"),
                    staleDate: nil
                ),
                dismissalPolicy: .immediate
            )
        }
    }
}
