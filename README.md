# ResoScan

ResoScan is an iOS SwiftUI app for real-time **surface scanning**, **accident detection**, and **road quality analysis**, with optional **Live Activity** updates on the Lock Screen / Dynamic Island.

## Features
- **Accident Detection Mode**
  - Detects impact from motion deltas, gyro spikes, sound intensity, and vibration thresholds
  - Displays pre/post impact samples
  - Triggers a countdown alert with quick actions
  - Can place an emergency phone call and send SOS coordinates
- **Road Quality Analyzer Mode**
  - Classifies road condition (`Smooth`, `Rough`, `Very Rough`)
  - Detects `Bump` / `Pothole` events
  - Computes comfort score and vibration RMS
- **Material Scan (demo flow)**
  - Starts a 5-second scan session
  - Streams motion/audio metrics
  - Produces material/structure/confidence placeholders
- **Live Activity Support**
  - Starts/stops a scan Live Activity through `ActivityKit`

## Tech Stack

- Swift
- SwiftUI
- ActivityKit / WidgetKit
- CoreMotion
- AVFoundation
- CoreLocation

## Project Structure

```text
ResoScan/
├── ResoScan/                         # Main app target
│   ├── UI/
│   │   ├── ContentView.swift
│   │   └── AccidentDetectionView.swift
│   ├── Sensor/
│   │   ├── Acoustic/RealSensorManager.swift
│   │   └── Motion/
│   │       ├── AccidentDetectionManager.swift
│   │       ├── BumpMotionRecorder.swift
│   │       └── RoadQualityAnalyzer.swift
│   ├── ViewModels/ScanSessionManager.swift
│   ├── EmergencyLocationManager.swift
│   └── ResoScanApp.swift
├── ResoScanLiveActivity/             # Widget extension target
├── ScanActivityAttributes.swift      # ActivityKit shared attributes
└── ScanLiveActivityManager.swift
```

## Requirements

- Xcode 15+
- iOS 16.1+ (for Live Activities)
- Physical iPhone recommended (motion/audio/location sensors are required)

## Getting Started

1. Open `ResoScan.xcodeproj` in Xcode.
2. Select the `ResoScan` scheme.
3. Set your Signing Team in **Signing & Capabilities**.
4. Build and run on a real device.
5. Grant permissions for microphone and location when prompted.

## Configuration

### 1) Emergency Phone Number

Current number is hard-coded in:

- `ResoScan/UI/ContentView.swift` (`emergencyNumber`)

Replace with your own emergency contact flow before production use.

### 2) SOS Backend Endpoint

Current endpoint is hard-coded in:

- `ResoScan/UI/ContentView.swift` (`sendSOS`)

```swift
http://10.21.160.171:3000/send-sos
```

Update this URL to your backend server.

### 3) Permissions (Info.plist)

The app uses:

- `NSLocationWhenInUseUsageDescription`
- `NSLocationAlwaysAndWhenInUseUsageDescription`

If you use microphone recording meters, ensure microphone usage description is present for your deployment target and policy requirements.

## How It Works

### Sensor Pipeline

- `RealSensorManager` captures:
  - Accelerometer-based vibration strength
  - Audio peak power normalized to `[0, 1]`
- `ContentView` also reads `deviceMotion` for acceleration/gyro magnitude.

### Accident Detection Logic

`AccidentDetectionManager` evaluates each sample against thresholds:

- High acceleration in g
- Sudden accel delta
- Gyro delta spike
- Sound spike
- Vibration threshold

On impact:

1. State changes `normal -> impact`
2. Pre/post samples are captured
3. After short delay, state becomes `alert`
4. UI presents countdown and emergency actions

### Road Quality Logic

`RoadQualityAnalyzer` maintains a rolling acceleration window and computes:

- RMS acceleration
- Spike count
- Event label (`Normal`, `Bump Detected`, `Pothole Detected`)
- Comfort score (`0...100`)
- Quality label (`Smooth`, `Rough`, `Very Rough`)

## Live Activity

- `ScanSessionManager` starts/stops scanning sessions.
- `ScanLiveActivityManager` requests/ends `Activity<ScanActivityAttributes>`.
- Widget UI is defined in `ResoScanLiveActivity/ResoScanLiveActivity.swift`.

## Notes

- Material/structure/confidence values in the scan screen are currently randomized placeholders.
- SOS uses a local network HTTP endpoint by default.
- This project is in prototype stage and should be hardened before production.

## Next Improvements

- Replace randomized scan output with real classification logic
- Move emergency config (phone/API URL) into app settings/environment config
- Add persistent scan history and export
- Add automated unit tests for threshold logic
- Improve ATS/network security configuration for production

## License

No license file is currently included in this repository.
