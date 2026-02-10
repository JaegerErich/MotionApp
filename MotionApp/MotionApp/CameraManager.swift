//
//  CameraManager.swift
//  MotionApp
//
//  AVFoundation-based live camera feed for iPhone.
//

import AVFoundation
import UIKit

final class CameraManager: NSObject, ObservableObject {

    @Published var currentFrame: CVPixelBuffer?
    @Published var error: Error?
    @Published var isSessionRunning = false

    /// Callback for each camera frame (CMSampleBuffer). Called on session queue; return quickly.
    var onSampleBuffer: ((CMSampleBuffer) -> Void)?

    private let captureSession = AVCaptureSession()
    private let videoOutput = AVCaptureVideoDataOutput()
    private let sessionQueue = DispatchQueue(label: "camera.session.queue")

    override init() {
        super.init()
    }

    func configure() {
        sessionQueue.async { [weak self] in
            self?.configureSession()
        }
    }

    func startSession() {
        sessionQueue.async { [weak self] in
            guard let self = self else { return }
            if !self.captureSession.isRunning {
                self.captureSession.startRunning()
                DispatchQueue.main.async { self.isSessionRunning = true }
            }
        }
    }

    func stopSession() {
        sessionQueue.async { [weak self] in
            guard let self = self else { return }
            if self.captureSession.isRunning {
                self.captureSession.stopRunning()
                DispatchQueue.main.async { self.isSessionRunning = false }
            }
        }
    }

    /// Use this session for AVCaptureVideoPreviewLayer so the camera feed is shown.
    var session: AVCaptureSession { captureSession }

    private func configureSession() {
        captureSession.beginConfiguration()
        captureSession.sessionPreset = .high

        guard let device = AVCaptureDevice.default(.builtInWideAngleCamera, for: .video, position: .front) else {
            DispatchQueue.main.async { [weak self] in
                self?.error = CameraError.noCamera
            }
            captureSession.commitConfiguration()
            return
        }

        do {
            let input = try AVCaptureDeviceInput(device: device)
            if captureSession.canAddInput(input) {
                captureSession.addInput(input)
            }

            videoOutput.setSampleBufferDelegate(self, queue: sessionQueue)
            videoOutput.alwaysDiscardsLateVideoFrames = true
            videoOutput.videoSettings = [
                kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA
            ]
            if captureSession.canAddOutput(videoOutput) {
                captureSession.addOutput(videoOutput)
            }

            if let connection = videoOutput.connection(with: .video) {
                connection.videoRotationAngle = 90
                if connection.isVideoMirroringSupported {
                    connection.isVideoMirrored = true
                }
            }
        } catch {
            DispatchQueue.main.async { [weak self] in
                self?.error = error
            }
        }

        captureSession.commitConfiguration()
    }
}

extension CameraManager: AVCaptureVideoDataOutputSampleBufferDelegate {

    func captureOutput(
        _ output: AVCaptureOutput,
        didOutput sampleBuffer: CMSampleBuffer,
        from connection: AVCaptureConnection
    ) {
        guard let pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer) else { return }
        onSampleBuffer?(sampleBuffer)
        DispatchQueue.main.async { [weak self] in
            self?.currentFrame = pixelBuffer
        }
    }
}

enum CameraError: LocalizedError {
    case noCamera

    var errorDescription: String? {
        switch self {
        case .noCamera: return "No front camera available."
        }
    }
}
