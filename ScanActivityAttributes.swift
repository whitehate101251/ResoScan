import ActivityKit

struct ScanActivityAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        var status: String
    }

    var scanName: String
}
