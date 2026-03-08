//
//  OverlayPanel.swift
//  menuclapp
//

import AppKit
import SwiftUI

// MARK: - Overlay View

struct OverlayView: View {
    @Environment(TicketStore.self) private var store

    var body: some View {
        HStack(spacing: 0) {
            OverlayMetric(value: store.assignedTicketCount, label: "Meine", color: .accentColor)
            Rectangle()
                .fill(Color(nsColor: .separatorColor))
                .frame(width: 1, height: 26)
            OverlayMetric(value: store.unassignedTicketCount, label: "Offen", color: .orange)
        }
        .frame(width: 200, height: 52)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .strokeBorder(.separator, lineWidth: 0.5)
        )
    }
}

private struct OverlayMetric: View {
    let value: Int
    let label: String
    let color: Color

    var body: some View {
        VStack(spacing: 2) {
            Text("\(value)")
                .font(.system(size: 20, weight: .bold, design: .rounded))
                .foregroundStyle(color)
            Text(label)
                .font(.system(size: 9, weight: .semibold))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Overlay Window Controller

class OverlayWindowController {
    private var panel: NSPanel?
    private weak var store: TicketStore?

    func startObserving(store: TicketStore) {
        guard self.store == nil else { return }
        self.store = store
        observe()
        applyCurrentState(store: store)
    }

    private func observe() {
        guard let store else { return }
        withObservationTracking {
            _ = store.showOverlay
        } onChange: { [weak self] in
            DispatchQueue.main.async {
                guard let self, let store = self.store else { return }
                self.applyCurrentState(store: store)
                self.observe()
            }
        }
    }

    private func applyCurrentState(store: TicketStore) {
        if store.showOverlay {
            if panel == nil { createPanel(store: store) }
            panel?.orderFrontRegardless()
        } else {
            panel?.orderOut(nil)
        }
    }

    private func createPanel(store: TicketStore) {
        let size = CGSize(width: 200, height: 52)
        let origin = savedOrigin(for: size)
        let panel = NSPanel(
            contentRect: NSRect(origin: origin, size: size),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.level = .floating
        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.hasShadow = true
        panel.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
        panel.isMovableByWindowBackground = true

        let hostingView = NSHostingView(rootView: OverlayView().environment(store))
        hostingView.frame = NSRect(origin: .zero, size: size)
        panel.contentView = hostingView

        NotificationCenter.default.addObserver(
            forName: NSWindow.didMoveNotification,
            object: panel,
            queue: .main
        ) { [weak panel] _ in
            guard let origin = panel?.frame.origin else { return }
            UserDefaults.standard.set(origin.x, forKey: "overlayX")
            UserDefaults.standard.set(origin.y, forKey: "overlayY")
        }

        self.panel = panel
    }

    private func savedOrigin(for size: CGSize) -> CGPoint {
        let x = UserDefaults.standard.double(forKey: "overlayX")
        let y = UserDefaults.standard.double(forKey: "overlayY")
        if x != 0 || y != 0 {
            return CGPoint(x: x, y: y)
        }
        let screen = NSScreen.main?.frame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        return CGPoint(
            x: screen.maxX - size.width - 20,
            y: screen.maxY - 24 - size.height - 12
        )
    }
}
