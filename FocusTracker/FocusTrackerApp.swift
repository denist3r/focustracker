//
//  FocusTrackerApp.swift
//  FocusTracker
//
//  Created by Denys Ryzhko on 17.02.2026.
//

import SwiftUI

@Observable
final class StatusModel {
    var statusText = "IDLE"
    var statusIcon = "moon.zzz.fill"
    var activeCategory: FocusCategory = .idle
    var elapsed = "--:--:--"
    var isTracking = false
    private var timer: Timer?

    init() {
        updateStatus()
        timer = Timer.scheduledTimer(withTimeInterval: 30, repeats: true) { [weak self] _ in
            self?.updateStatus()
        }
    }

    func updateStatus() {
        let status = TimewarriorReader.currentStatus()
        activeCategory = status.category
        elapsed = status.elapsed
        isTracking = status.isTracking
        if status.isTracking {
            statusText = status.category.displayName
            statusIcon = status.category.icon
        } else {
            statusText = "IDLE"
            statusIcon = "moon.zzz.fill"
        }
    }
}

@main
struct FocusTrackerApp: App {
    @State private var model = StatusModel()

    var body: some Scene {
        MenuBarExtra {
            Button("Quit FocusTracker") {
                NSApplication.shared.terminate(nil)
            }
            .keyboardShortcut("q")
        } label: {
            HStack(spacing: 4) {
                Image(systemName: model.statusIcon)
                Text(model.statusText)
            }
        }
        .menuBarExtraStyle(.menu)
    }
}
