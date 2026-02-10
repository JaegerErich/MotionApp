//
//  PoseEstimator.swift
//  MotionApp
//
//  Uses PoseLandmarkerService (MediaPipe) in LIVE_STREAM mode. Processes
//  CMSampleBuffer frames from the camera and exposes 33 BlazePose landmarks.
//

import Foundation
import CoreMedia

final class PoseEstimator: NSObject, ObservableObject {

    @Published var currentLandmarks: PoseLandmarks?
    @Published var viewSize: CGSize = .zero

    private let landmarkerService = PoseLandmarkerService()
    private var onLandmarks: ((PoseLandmarks?, CMTime) -> Void)?

    override init() {
        super.init()
        landmarkerService.delegate = self
    }

    /// Connect camera sample buffers to pose detection. Call from ContentView when camera is ready.
    func connectToCamera(_ onSampleBuffer: @escaping (CMSampleBuffer) -> Void) {
        // Caller (ContentView) sets CameraManager.onSampleBuffer to a closure that calls
        // landmarkerService.detectAsync(sampleBuffer). So we don't need to pass onSampleBuffer here;
        // we just need the caller to wire: camera.onSampleBuffer = { [poseEstimator] buf in poseEstimator.processFrame(buf) }
    }

    func processFrame(_ sampleBuffer: CMSampleBuffer) {
        landmarkerService.detectAsync(sampleBuffer: sampleBuffer)
    }

    /// Optional: get notified of new landmarks (e.g. for Grader).
    func setLandmarksCallback(_ block: @escaping (PoseLandmarks?, CMTime) -> Void) {
        onLandmarks = block
    }
}

extension PoseEstimator: PoseLandmarkerServiceDelegate {

    func poseLandmarkerService(_ service: PoseLandmarkerService, didReceive result: PoseLandmarks?, timestamp: CMTime) {
        DispatchQueue.main.async { [weak self] in
            self?.currentLandmarks = result
            self?.onLandmarks?(result, timestamp)
        }
    }

    func poseLandmarkerService(_ service: PoseLandmarkerService, didFailWithError error: Error) {
        DispatchQueue.main.async { [weak self] in
            self?.currentLandmarks = nil
        }
    }
}

// MARK: - BlazePose 33 skeleton edges (for wireframe overlay)

extension PoseEstimator {

    /// Pairs of landmark indices that form skeleton lines (BlazePose topology).
    static let skeletonConnections: [(Int, Int)] = [
        (0, 1), (1, 2), (2, 3), (3, 7),   // face L
        (0, 4), (4, 5), (5, 6), (6, 8),   // face R
        (9, 10),                            // mouth
        (11, 12),                           // shoulders
        (11, 13), (13, 15),                 // L arm: shoulder -> elbow -> wrist
        (12, 14), (14, 16),                 // R arm
        (11, 23), (12, 24), (23, 24),       // torso
        (23, 25), (25, 27),                 // L leg
        (24, 26), (26, 28),                 // R leg
        (15, 17), (15, 19), (15, 21),       // L hand
        (16, 18), (16, 20), (16, 22),       // R hand
        (27, 29), (27, 31), (28, 30), (28, 32) // feet
    ]

    /// Convert normalized landmarks (0...1) to view coordinates.
    func landmarksInView(_ landmarks: PoseLandmarks?) -> [CGPoint]? {
        guard let landmarks = landmarks, viewSize.width > 0, viewSize.height > 0 else { return nil }
        return landmarks.points.map { p in
            CGPoint(x: CGFloat(p.x) * viewSize.width, y: (1 - CGFloat(p.y)) * viewSize.height)
        }
    }
}
