//
//  Grader.swift
//  MotionApp
//
//  Grading logic: Dangle Count (wrists >200px apart in <0.5s) and
//  Combo (orange glow when high hand-speed maintained >5 seconds).
//

import Foundation
import CoreMedia

final class Grader: ObservableObject {

    @Published var dangleCount: Int = 0
    @Published var isComboActive: Bool = false  // true → show orange glow

    /// View size used to convert normalized coords to pixels.
    var viewSize: CGSize = .zero

    private let dangleDistanceThreshold: CGFloat = 200
    private let dangleTimeWindow: TimeInterval = 0.5
    private let comboSpeedThreshold: CGFloat = 150   // pixels per second (tune as needed)
    private let comboHoldDuration: TimeInterval = 5

    private var wristHistory: [(timestamp: TimeInterval, left: CGPoint, right: CGPoint)] = []
    private let maxHistory: Int = 60
    private var lastLeft: CGPoint?
    private var lastRight: CGPoint?
    private var lastTimestamp: TimeInterval = 0
    private var highSpeedStartTime: TimeInterval?

    func processLandmarks(_ landmarks: PoseLandmarks?, timestamp: CMTime, viewSize: CGSize) {
        self.viewSize = viewSize
        guard let landmarks = landmarks,
              let left = landmarks.leftWrist,
              let right = landmarks.rightWrist else {
            return
        }
        let t = CMTimeGetSeconds(timestamp)
        let leftP = CGPoint(x: CGFloat(left.x) * viewSize.width, y: (1 - CGFloat(left.y)) * viewSize.height)
        let rightP = CGPoint(x: CGFloat(right.x) * viewSize.width, y: (1 - CGFloat(right.y)) * viewSize.height)

        // Dangle: wrists move more than 200px apart within 0.5s
        let dist = hypot(leftP.x - rightP.x, leftP.y - rightP.y)
        wristHistory.append((t, leftP, rightP))
        if wristHistory.count > maxHistory { wristHistory.removeFirst() }
        if let past = wristHistory.first(where: { t - $0.timestamp >= dangleTimeWindow }) {
            let pastDist = hypot(past.left.x - past.right.x, past.left.y - past.right.y)
            if pastDist < dangleDistanceThreshold && dist >= dangleDistanceThreshold {
                DispatchQueue.main.async { [weak self] in
                    self?.dangleCount += 1
                }
            }
        }

        // Hand speed (pixels per second) from last frame
        var speed: CGFloat = 0
        if let l = lastLeft, let r = lastRight, lastTimestamp > 0, t > lastTimestamp {
            let dt = CGFloat(t - lastTimestamp)
            if dt > 0 {
                let leftSpeed = hypot(leftP.x - l.x, leftP.y - l.y) / dt
                let rightSpeed = hypot(rightP.x - r.x, rightP.y - r.y) / dt
                speed = (leftSpeed + rightSpeed) / 2
            }
        }
        lastLeft = leftP
        lastRight = rightP
        lastTimestamp = t

        // Combo: high hand-speed maintained >5s
        if speed >= comboSpeedThreshold {
            let start = highSpeedStartTime ?? t
            highSpeedStartTime = start
            if t - start >= comboHoldDuration {
                DispatchQueue.main.async { [weak self] in
                    self?.isComboActive = true
                }
            }
        } else {
            highSpeedStartTime = nil
            DispatchQueue.main.async { [weak self] in
                self?.isComboActive = false
            }
        }
    }

    func reset() {
        dangleCount = 0
        isComboActive = false
        wristHistory.removeAll()
        lastLeft = nil
        lastRight = nil
        highSpeedStartTime = nil
    }
}
