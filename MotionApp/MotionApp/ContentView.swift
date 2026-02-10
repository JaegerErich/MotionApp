//
//  ContentView.swift
//  MotionApp
//
//  Live camera + skeletal wireframe overlay, focus area, Dangle Count, and Combo (orange glow).
//

import SwiftUI

struct ContentView: View {

    @StateObject private var cameraManager = CameraManager()
    @StateObject private var poseEstimator = PoseEstimator()
    @StateObject private var grader = Grader()

    var body: some View {
        GeometryReader { geo in
            ZStack {
                // Camera + wireframe
                CameraPreview(cameraManager: cameraManager, poseEstimator: poseEstimator)
                    .ignoresSafeArea()

                // Focus area (center) — where the player should stand
                focusFrame(in: geo.size)

                // HUD: Dangle Count + Combo
                VStack {
                    HStack(spacing: 24) {
                        dangleCountLabel
                        comboLabel
                    }
                    .padding(.top, 60)
                    Spacer()
                }
            }
            .onAppear {
                poseEstimator.viewSize = geo.size
                grader.viewSize = geo.size
                setup()
            }
        }
        .onDisappear { cameraManager.stopSession() }
    }

    private func focusFrame(in size: CGSize) -> some View {
        let w = min(size.width * 0.7, 280)
        let h = min(size.height * 0.5, 400)
        return RoundedRectangle(cornerRadius: 12)
            .stroke(Color.white.opacity(0.7), lineWidth: 3)
            .frame(width: w, height: h)
            .position(x: size.width / 2, y: size.height / 2)
    }

    private var dangleCountLabel: some View {
        Text("Dangles: \(grader.dangleCount)")
            .font(.title2.bold())
            .foregroundColor(.white)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(Color.black.opacity(0.5))
            .cornerRadius(10)
    }

    private var comboLabel: some View {
        let active = grader.isComboActive
        return Text("Combo")
            .font(.title2.bold())
            .foregroundColor(active ? .orange : .white)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(active ? Color.orange.opacity(0.4) : Color.black.opacity(0.5))
                    .shadow(color: active ? .orange : .clear, radius: 12)
            )
    }

    private func setup() {
        poseEstimator.setLandmarksCallback { [grader] landmarks, timestamp in
            grader.processLandmarks(landmarks, timestamp: timestamp, viewSize: grader.viewSize)
        }
        cameraManager.onSampleBuffer = { [poseEstimator] buffer in
            poseEstimator.processFrame(buffer)
        }
        cameraManager.configure()
        cameraManager.startSession()
    }
}

#Preview {
    ContentView()
}
