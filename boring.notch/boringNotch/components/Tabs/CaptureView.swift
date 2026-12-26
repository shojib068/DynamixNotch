//
//  CaptureView.swift
//  boringNotch
//

import SwiftUI

/// The Capture tab: camera, screenshots and screen recording.
struct CaptureView: View {
    @EnvironmentObject var vm: BoringViewModel
    @ObservedObject private var capture = CaptureManager.shared
    @ObservedObject private var webcamManager = WebcamManager.shared

    var body: some View {
        HStack(spacing: 16) {
            camera
            VStack(spacing: 10) {
                HStack(spacing: 8) {
                    Group {
                        CaptureButton(title: "Area", icon: "rectangle.dashed") { capture.capture(.area, from: vm) }
                        CaptureButton(title: "Window", icon: "macwindow") { capture.capture(.window, from: vm) }
                        CaptureButton(title: "Screen", icon: "display") { capture.capture(.screen, from: vm) }
                    }
                    .disabled(capture.isBusy)
                    Divider().frame(height: 44)
                    recordButton
                        .disabled(capture.isBusy && !capture.isRecording)
                }
                statusLine
                    .frame(height: 18)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .onAppear { webcamManager.refreshAuthorizationStatus() }
    }

    private var camera: some View {
        CameraPreviewView(webcamManager: webcamManager)
            .overlay(alignment: .bottom) {
                if webcamManager.isSessionRunning {
                    Button { capture.takePhoto() } label: {
                        Circle()
                            .fill(.white)
                            .frame(width: 22, height: 22)
                            .padding(3)
                            .overlay { Circle().stroke(.white, lineWidth: 2) }
                            .contentShape(Circle())
                    }
                    .buttonStyle(.plain)
                    .disabled(capture.isBusy)
                    .help("Take photo")
                    .accessibilityLabel("Take photo")
                    .padding(.bottom, 8)
                }
            }
    }

    @ViewBuilder
    private var recordButton: some View {
        if capture.isRecording {
            CaptureButton(title: "Stop", icon: "stop.fill", tint: .red) { capture.stopRecording() }
        } else {
            CaptureButton(title: "Record", icon: "record.circle", tint: .red) { capture.capture(.recording, from: vm) }
        }
    }

    @ViewBuilder
    private var statusLine: some View {
        Group {
            if let start = capture.recordingStartedAt {
                HStack(spacing: 6) {
                    Circle().fill(.red).frame(width: 7, height: 7)
                    Text("Recording")
                    Text(start, style: .timer).monospacedDigit()
                }
            } else {
                switch capture.status {
                case .idle:
                    Text("Saves to Pictures › DynamixNotch")
                case .saved(let path):
                    HStack(spacing: 6) {
                        Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                        Text("Saved")
                        Button("Show in Finder") { capture.reveal(path) }
                            .buttonStyle(.plain)
                            .foregroundStyle(.white)
                            .underline()
                    }
                case .failed(let message):
                    Text(message).foregroundStyle(.orange)
                case .needsPermission:
                    HStack(spacing: 6) {
                        Text("Allow screen recording, then reopen the app")
                        Button("Settings") { capture.openPermissionSettings() }
                            .buttonStyle(.plain)
                            .foregroundStyle(.white)
                            .underline()
                    }
                }
            }
        }
        .font(.caption)
        .foregroundStyle(.gray)
        .lineLimit(1)
    }
}

private struct CaptureButton: View {
    let title: LocalizedStringKey
    let icon: String
    var tint: Color = .white
    let action: () -> Void

    @State private var isHovering = false
    @Environment(\.isEnabled) private var isEnabled

    var body: some View {
        Button(action: action) {
            VStack(spacing: 6) {
                Image(systemName: icon)
                    .font(.system(size: 20))
                    .foregroundStyle(tint)
                    .frame(height: 24)
                Text(title)
                    .font(.caption)
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 68)
            .background(.white.opacity(isHovering ? 0.16 : 0.08), in: RoundedRectangle(cornerRadius: 12))
            .contentShape(RoundedRectangle(cornerRadius: 12))
        }
        .buttonStyle(.plain)
        .opacity(isEnabled ? 1 : 0.4)
        .onHover { isHovering = $0 }
    }
}

/// Shown either side of the closed notch while the screen is being recorded.
struct RecordingLiveActivity: View {
    static let sideWidth: CGFloat = 44
    /// How much wider than the closed notch this is.
    static let extraWidth: CGFloat = 2 * sideWidth - 20

    let startedAt: Date
    let notchWidth: CGFloat

    var body: some View {
        HStack(spacing: 0) {
            Circle()
                .fill(.red)
                .frame(width: 9, height: 9)
                .frame(width: Self.sideWidth)
            Color.black.frame(width: max(0, notchWidth - 20))
            Text(startedAt, style: .timer)
                .font(.caption)
                .monospacedDigit()
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .multilineTextAlignment(.center)
                .frame(width: Self.sideWidth)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Recording screen")
    }
}
