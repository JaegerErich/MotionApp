//
//  CameraPreview.swift
//  MotionApp
//
//  Live camera feed with skeletal wireframe overlay (BlazePose 33 landmarks).
//

import SwiftUI
import AVFoundation

// MARK: - UIKit camera + overlay

final class CameraPreviewView: UIView {

    var overlayLayer = CALayer()
    var shapeLayer = CAShapeLayer()
    var jointsLayer = CAShapeLayer()
    var wireframeConnections: [(Int, Int)] = PoseEstimator.skeletonConnections

    override class var layerClass: AnyClass { AVCaptureVideoPreviewLayer.self }

    override init(frame: CGRect) {
        super.init(frame: frame)
        (layer as? AVCaptureVideoPreviewLayer)?.videoGravity = .resizeAspectFill
        overlayLayer.backgroundColor = UIColor.clear.cgColor
        layer.addSublayer(overlayLayer)
        shapeLayer.strokeColor = UIColor.systemGreen.cgColor
        shapeLayer.fillColor = UIColor.clear.cgColor
        shapeLayer.lineWidth = 2.5
        shapeLayer.lineCap = .round
        overlayLayer.addSublayer(shapeLayer)
        jointsLayer.fillColor = UIColor.systemGreen.cgColor
        overlayLayer.addSublayer(jointsLayer)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func setSession(_ session: AVCaptureSession) {
        (layer as? AVCaptureVideoPreviewLayer)?.session = session
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        (layer as? AVCaptureVideoPreviewLayer)?.frame = bounds
        overlayLayer.frame = bounds
        shapeLayer.frame = bounds
        jointsLayer.frame = bounds
    }

    func updateWireframe(points: [CGPoint]?) {
        guard let points = points, !points.isEmpty else {
            shapeLayer.path = nil
            jointsLayer.path = nil
            return
        }
        let path = CGMutablePath()
        for (i, j) in wireframeConnections where i < points.count && j < points.count {
            path.move(to: points[i])
            path.addLine(to: points[j])
        }
        shapeLayer.path = path
        let jointsPath = CGMutablePath()
        for p in points {
            jointsPath.addEllipse(in: CGRect(x: p.x - 3, y: p.y - 3, width: 6, height: 6))
        }
        jointsLayer.path = jointsPath
    }
}

// MARK: - SwiftUI

struct CameraPreview: UIViewRepresentable {

    let cameraManager: CameraManager
    @ObservedObject var poseEstimator: PoseEstimator

    func makeUIView(context: Context) -> CameraPreviewView {
        let view = CameraPreviewView()
        view.setSession(cameraManager.session)
        return view
    }

    func updateUIView(_ uiView: CameraPreviewView, context: Context) {
        let points = poseEstimator.landmarksInView(poseEstimator.currentLandmarks)
        uiView.updateWireframe(points: points)
    }
}
