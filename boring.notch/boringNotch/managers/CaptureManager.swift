//
//  CaptureManager.swift
//  boringNotch
//

import AppKit
import CoreGraphics
import SwiftUI

/// Raw values are understood by the XPC helper, which runs the capture outside the sandbox.
enum ScreenCaptureMode: String {
    case area, window, screen, recording
}

@MainActor
final class CaptureManager: ObservableObject {
    static let shared = CaptureManager()

    enum Status: Equatable {
        case idle
        case saved(path: String)
        case failed(String)
        case needsPermission
    }

    @Published private(set) var status: Status = .idle
    @Published private(set) var recordingStartedAt: Date?
    /// True from the moment a capture is requested until its file is written.
    @Published private(set) var isBusy = false

    var isRecording: Bool { recordingStartedAt != nil }

    private init() {}

    func capture(_ mode: ScreenCaptureMode, from vm: BoringViewModel) {
        guard !isBusy else { return }
        guard CGPreflightScreenCaptureAccess() else {
            status = .needsPermission
            CGRequestScreenCaptureAccess()
            return
        }

        isBusy = true
        status = .idle
        let display = Self.displayIndex(forScreenUUID: vm.screenUUID)

        Task {
            // Get the open notch out of the picture first
            withAnimation(.smooth) { vm.close() }
            try? await Task.sleep(for: .milliseconds(600))

            if mode == .recording {
                withAnimation(.smooth) { recordingStartedAt = .now }
            }
            let path = await XPCHelperClient.shared.captureScreen(mode: mode, display: display)

            withAnimation(.smooth) { recordingStartedAt = nil }
            isBusy = false
            if let path {
                status = .saved(path: path)
            } else if mode == .recording || mode == .screen {
                status = .failed("Capture failed")
            }  // Otherwise the user pressed Escape

            // The next time the notch opens, show the result
            BoringViewCoordinator.shared.currentView = .capture
        }
    }

    func stopRecording() {
        XPCHelperClient.shared.stopScreenRecording()
    }

    func takePhoto() {
        guard !isBusy else { return }
        isBusy = true
        WebcamManager.shared.capturePhoto { data in
            Task { @MainActor in
                var path: String?
                if let data {
                    path = await XPCHelperClient.shared.savePhoto(data)
                }
                self.isBusy = false
                self.status = path.map { .saved(path: $0) } ?? .failed("Couldn't take photo")
            }
        }
    }

    func reveal(_ path: String) {
        XPCHelperClient.shared.revealCapture(path)
    }

    func openPermissionSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture") {
            NSWorkspace.shared.open(url)
        }
    }

    /// `screencapture` numbers displays from 1, starting with the main one.
    private static func displayIndex(forScreenUUID uuid: String?) -> Int {
        guard let screen = uuid.flatMap({ NSScreen.screen(withUUID: $0) }),
              let id = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? CGDirectDisplayID
        else { return 1 }

        var displays = [CGDirectDisplayID](repeating: 0, count: 16)
        var count: UInt32 = 0
        guard CGGetActiveDisplayList(UInt32(displays.count), &displays, &count) == .success,
              let index = displays.prefix(Int(count)).firstIndex(of: id)
        else { return 1 }
        return index + 1
    }
}
