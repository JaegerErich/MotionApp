//
//  PoseLandmarkerService.swift
//  MotionApp
//
//  MediaPipe Pose Landmarker with LIVE_STREAM mode. Processes CMSampleBuffer
//  frames and returns 33 BlazePose landmarks via delegate.
//
//  Dependency: MediaPipeTasksVision (CocoaPods). See README.
//

import Foundation
import CoreMedia

// MARK: - Landmark model (used by UI and Grader)

struct PoseLandmark {
    let x: Float  // normalized 0...1
    let y: Float
    let z: Float
    let visibility: Float?
}

/// One pose = 33 landmarks (BlazePose). Indices: 15 = left_wrist, 16 = right_wrist.
struct PoseLandmarks {
    static let count = 33
    let points: [PoseLandmark]

    var leftWrist: PoseLandmark?  { points.count > 16 ? points[15] : nil }
    var rightWrist: PoseLandmark? { points.count > 16 ? points[16] : nil }
}

/// Delegate for live-stream pose results (called on background queue).
protocol PoseLandmarkerServiceDelegate: AnyObject {
    func poseLandmarkerService(_ service: PoseLandmarkerService, didReceive result: PoseLandmarks?, timestamp: CMTime)
    func poseLandmarkerService(_ service: PoseLandmarkerService, didFailWithError error: Error)
}

// MARK: - Service (stub compiles without MediaPipe; replace with MediaPipe implementation when pod added)

final class PoseLandmarkerService: NSObject, ObservableObject {

    weak var delegate: PoseLandmarkerServiceDelegate?
    private let processingQueue = DispatchQueue(label: "pose.landmarker.queue")
    private var nextTimestamp = CMTime.zero

    override init() {
        super.init()
    }

    func detectAsync(sampleBuffer: CMSampleBuffer) {
        let timestamp = CMSampleBufferGetPresentationTimeStamp(sampleBuffer)
        processingQueue.async { [weak self] in
            guard let self = self else { return }
            // Stub: no MediaPipe linked — deliver nil so UI and Grader still run.
            // When MediaPipeTasksVision is added via CocoaPods, initialize
            // PoseLandmarker with runningMode: .liveStream and call detectAsync
            // with MPImage from the pixel buffer; implement PoseLandmarkerLiveStreamDelegate
            // and convert result.landmarks to PoseLandmarks and call delegate here.
            self.delegate?.poseLandmarkerService(self, didReceive: nil, timestamp: timestamp)
        }
    }
}

enum PoseLandmarkerError: LocalizedError {
    case mediaPipeNotLinked
    case modelNotFound

    var errorDescription: String? {
        switch self {
        case .mediaPipeNotLinked: return "MediaPipeTasksVision not linked. Add via CocoaPods (see README)."
        case .modelNotFound: return "Pose landmarker .task model not found in bundle."
        }
    }
}
