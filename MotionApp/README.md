# Bender MotionApp — Phase 2

SwiftUI app for live pose tracking with **Google MediaPipe Pose Landmarker** (BlazePose 33 landmarks), camera feed, skeletal wireframe overlay, and grading logic (Dangle Count + Combo).

## Project structure

- **MotionAppApp.swift** — App entry point
- **ContentView.swift** — Main UI: camera preview, focus frame, Dangle Count, Combo (orange glow)
- **CameraManager.swift** — AVFoundation live camera; exposes `session` for preview and `onSampleBuffer` for frames
- **PoseLandmarkerService.swift** — MediaPipe Pose Landmarker (LIVE_STREAM); stub compiles without pod; replace with real implementation when dependency is added
- **PoseEstimator.swift** — Processes `CMSampleBuffer` via service; exposes 33 landmarks and skeleton connections for overlay
- **CameraPreview.swift** — `UIViewRepresentable`: camera layer + wireframe overlay (lines + joints)
- **Grader.swift** — **Dangle Count**: if left_wrist and right_wrist move more than 200px apart in under 0.5s, increment. **Combo**: orange glow when high hand-speed is maintained for more than 5 seconds.

## Dependency: MediaPipe Tasks Vision

As of 2024/2025, **MediaPipeTasksVision** is typically added via **CocoaPods** (SPM support is limited). To enable real pose detection:

1. In the project directory (same level as this README), create a **Podfile**:

```ruby
platform :ios, '14.0'
use_frameworks!

target 'MotionApp' do
  pod 'MediaPipeTasksVision'
end
```

2. Run `pod install`, then open the **`.xcworkspace`** (not `.xcodeproj`).

3. Download the Pose Landmarker task asset:
   - From [MediaPipe Pose Landmarker](https://ai.google.dev/edge/mediapipe/solutions/vision/pose_landmarker#models), get the **lite** or **full** `.task` bundle.
   - Add `pose_landmarker_lite.task` (or `pose_landmarker.task`) to the app target (Copy Bundle Resources).

4. In **PoseLandmarkerService.swift**, replace the stub `detectAsync` implementation with the real MediaPipe flow:
   - Initialize `PoseLandmarker` with `PoseLandmarkerOptions()`, `runningMode: .liveStream`, and set `poseLandmarkerLiveStreamDelegate = self`.
   - In `detectAsync(sampleBuffer:)`, create an `MPImage` from the buffer and call `poseLandmarker.detectAsync(image:timestampInMilliseconds:)`.
   - Implement `PoseLandmarkerLiveStreamDelegate`: in the callback, convert `PoseLandmarkerResult.landmarks` (e.g. first pose) into `PoseLandmarks` (33 `PoseLandmark` points) and call `delegate?.poseLandmarkerService(self, didReceive: timestamp:)`.

Until the pod and model are added, the app runs with no pose data (wireframe stays empty; Dangle/Combo stay at 0).

## Creating the Xcode project (first time)

If you don’t have an Xcode project yet:

1. In Xcode: **File → New → Project** → **iOS → App**.
2. Product Name: **MotionApp**, Interface: **SwiftUI**, Language: **Swift**, minimum deployment iOS 14.
3. Save it in the folder that contains the `MotionApp` source folder (so the `MotionApp` group with the Swift files is alongside the new `.xcodeproj`).
4. Delete the default SwiftUI files Xcode created for the app if they conflict (e.g. keep only one `MotionAppApp.swift` and `ContentView.swift` — use the ones from this repo).
5. Add the `MotionApp` source folder to the app target: **File → Add Files to "MotionApp"** → select the `MotionApp` folder (the one with `MotionAppApp.swift`, `CameraManager.swift`, etc.) and ensure the app target is checked. Add **Info.plist** to the target if needed (in Target → Info or Build Settings).
6. For camera: the target must have **Privacy - Camera Usage Description** (already in **Info.plist**).

Then, to use MediaPipe, add the Podfile (see above), run `pod install`, and open the **.xcworkspace**.

## Running the app

1. Open **MotionApp.xcworkspace** in Xcode (after `pod install`) or **MotionApp.xcodeproj** if not using CocoaPods.
2. Select an iPhone simulator or device.
3. Build and run. Grant camera access when prompted.
4. Stand in the **focus frame** (center). With MediaPipe linked and the model in the bundle, the green wireframe appears over the body; Dangle Count and Combo update from **Grader**.

## Grading logic (Grader.swift)

- **Dangle Count**: Uses a short history of left_wrist and right_wrist positions. If wrists go from within 200px to more than 200px apart within 0.5 seconds, the counter increments.
- **Combo**: Average hand speed (both wrists) in pixels per second is computed each frame. If it stays above a threshold (default 150 px/s) for more than 5 seconds, `isComboActive` is set and the Combo label glows orange.

You can tune `dangleDistanceThreshold`, `dangleTimeWindow`, `comboSpeedThreshold`, and `comboHoldDuration` in `Grader.swift`.
