import SwiftUI
import AppKit

enum MainWindow {
    static let id = "main"

    static func windowDidOpen() {
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
    }

    static func windowDidClose() {
        NSApp.setActivationPolicy(.accessory)
    }
}

/// Button in the panel header that opens the bigger window
struct OpenWindowButton: View {
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        Button {
            openWindow(id: MainWindow.id)
            NSApp.activate(ignoringOtherApps: true)
        } label: {
            Image(systemName: "macwindow")
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 28, height: 28)
                .background(Circle().fill(Color.white.opacity(0.1)))
                .overlay(Circle().strokeBorder(Color.white.opacity(0.2), lineWidth: 1))
        }
        .buttonStyle(PressableStyle())
        .help(L10n.openWindow)
    }
}
