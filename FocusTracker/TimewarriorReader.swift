// TimewarriorReader.swift
// FocusTracker
//
// Reads the current tracking status from timewarrior (`timew`).

import SwiftUI

// MARK: - Data Model

enum FocusCategory: String, CaseIterable {
    case work     = "WORK"
    case learning = "LEARNING"
    case linux    = "LINUX"
    case waste    = "WASTE"
    case idle     = "IDLE"

    var displayName: String { rawValue }

    var icon: String {
        switch self {
        case .work:     return "laptopcomputer"
        case .learning: return "book.fill"
        case .linux:    return "terminal.fill"
        case .waste:    return "flame.fill"
        case .idle:     return "moon.zzz.fill"
        }
    }

    var color: Color {
        switch self {
        case .work:     return .blue
        case .learning: return .green
        case .linux:    return .orange
        case .waste:    return .red
        case .idle:     return .gray
        }
    }
}

// MARK: - Timewarrior Reader

struct TimewarriorReader {
    /// Runs `timew` and parses the current tracking tag + elapsed time.
    static func currentStatus() -> (category: FocusCategory, elapsed: String, isTracking: Bool) {
        let timewPaths = [
            "/opt/homebrew/bin/timew",
            "/usr/local/bin/timew",
            "/usr/bin/timew"
        ]

        guard let timewPath = timewPaths.first(where: { FileManager.default.fileExists(atPath: $0) }) else {
            return (.idle, "--:--:--", false)
        }

        let process = Process()
        let pipe = Pipe()
        process.executableURL = URL(fileURLWithPath: timewPath)
        process.arguments = []
        process.standardOutput = pipe
        process.standardError = FileHandle.nullDevice

        do {
            try process.run()
            process.waitUntilExit()
        } catch {
            return (.idle, "--:--:--", false)
        }

        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        guard let output = String(data: data, encoding: .utf8) else {
            return (.idle, "--:--:--", false)
        }

        if output.contains("no active") || process.terminationStatus != 0 {
            return (.idle, "--:--:--", false)
        }

        let lines = output.components(separatedBy: "\n")
        var detectedCategory: FocusCategory = .idle
        var elapsed = "00:00:00"

        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)

            if trimmed.hasPrefix("Tracking") {
                let tag = trimmed
                    .replacingOccurrences(of: "Tracking", with: "")
                    .trimmingCharacters(in: .whitespaces)
                    .uppercased()
                    .replacingOccurrences(of: "\"", with: "")

                detectedCategory = FocusCategory(rawValue: tag) ?? .idle
            }

            if trimmed.hasPrefix("Total") {
                let parts = trimmed.components(separatedBy: .whitespaces).filter { !$0.isEmpty }
                if let last = parts.last {
                    elapsed = last
                }
            }
        }

        return (detectedCategory, elapsed, true)
    }
}
