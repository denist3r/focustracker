// FocusStatusWidget.swift
// A macOS WidgetKit extension that displays your current focus/tracking status
// by reading the output of `timew` (timewarrior).
//
// Requirements:
//   - macOS 14+ (Sonoma) / WidgetKit for macOS
//   - timewarrior (`timew`) installed and accessible at /usr/local/bin/timew or /opt/homebrew/bin/timew
//   - The companion bash script that starts/stops tracking with categories:
//     WORK, LEARNING, LINUX, WASTE, STOP

import WidgetKit
import SwiftUI

// MARK: - Data Model

struct FocusEntry: TimelineEntry {
    let date: Date
    let category: FocusCategory
    let elapsed: String
    let isTracking: Bool
}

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

        // --- Get current tracking info ---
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

        // If timew says "There is no active time tracking."
        if output.contains("no active") || process.terminationStatus != 0 {
            return (.idle, "--:--:--", false)
        }

        // Parse the tag (category) from timew output
        // Typical output:
        //   Tracking WORK
        //     Started 2024-01-15T10:00:00
        //     Current               01:23:45
        //     Total                 01:23:45
        let lines = output.components(separatedBy: "\n")
        var detectedCategory: FocusCategory = .idle
        var elapsed = "00:00:00"

        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespaces)

            // Match "Tracking WORK" or "Tracking LEARNING" etc.
            if trimmed.hasPrefix("Tracking") {
                let tag = trimmed
                    .replacingOccurrences(of: "Tracking", with: "")
                    .trimmingCharacters(in: .whitespaces)
                    .uppercased()
                    // Handle tags with quotes
                    .replacingOccurrences(of: "\"", with: "")

                detectedCategory = FocusCategory(rawValue: tag) ?? .idle
            }

            // Match "Total  01:23:45"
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

// MARK: - Timeline Provider

struct FocusTimelineProvider: TimelineProvider {

    func placeholder(in context: Context) -> FocusEntry {
        FocusEntry(date: .now, category: .work, elapsed: "01:23:45", isTracking: true)
    }

    func getSnapshot(in context: Context, completion: @escaping (FocusEntry) -> Void) {
        let status = TimewarriorReader.currentStatus()
        let entry = FocusEntry(
            date: .now,
            category: status.category,
            elapsed: status.elapsed,
            isTracking: status.isTracking
        )
        completion(entry)
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<FocusEntry>) -> Void) {
        let status = TimewarriorReader.currentStatus()
        let entry = FocusEntry(
            date: .now,
            category: status.category,
            elapsed: status.elapsed,
            isTracking: status.isTracking
        )

        // Refresh every 60 seconds to keep elapsed time somewhat current
        let refreshDate = Calendar.current.date(byAdding: .second, value: 60, to: .now)!
        let timeline = Timeline(entries: [entry], policy: .after(refreshDate))
        completion(timeline)
    }
}

// MARK: - Widget Views

struct FocusWidgetSmallView: View {
    let entry: FocusEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            // Status indicator
            HStack(spacing: 6) {
                Circle()
                    .fill(entry.isTracking ? entry.category.color : .gray.opacity(0.4))
                    .frame(width: 8, height: 8)

                Text(entry.isTracking ? "TRACKING" : "IDLE")
                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                    .foregroundStyle(.secondary)
            }

            Spacer()

            // Category icon + name
            Image(systemName: entry.category.icon)
                .font(.system(size: 24))
                .foregroundStyle(entry.category.color)

            Text(entry.category.displayName)
                .font(.system(size: 18, weight: .bold, design: .monospaced))
                .foregroundStyle(entry.category.color)

            // Elapsed time
            if entry.isTracking {
                Text(entry.elapsed)
                    .font(.system(size: 13, weight: .medium, design: .monospaced))
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
    }
}

struct FocusWidgetMediumView: View {
    let entry: FocusEntry

    var body: some View {
        HStack(spacing: 16) {
            // Left: Icon
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(entry.category.color.opacity(0.15))
                    .frame(width: 60, height: 60)

                Image(systemName: entry.category.icon)
                    .font(.system(size: 28))
                    .foregroundStyle(entry.category.color)
            }

            // Right: Info
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Circle()
                        .fill(entry.isTracking ? .green : .gray.opacity(0.4))
                        .frame(width: 8, height: 8)

                    Text(entry.isTracking ? "TRACKING" : "IDLE")
                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                        .foregroundStyle(.secondary)
                }

                Text(entry.category.displayName)
                    .font(.system(size: 22, weight: .bold, design: .monospaced))
                    .foregroundStyle(entry.category.color)

                if entry.isTracking {
                    HStack(spacing: 4) {
                        Image(systemName: "clock")
                            .font(.system(size: 12))
                        Text(entry.elapsed)
                            .font(.system(size: 14, weight: .medium, design: .monospaced))
                    }
                    .foregroundStyle(.secondary)
                }
            }

            Spacer()

            // Right edge: category pills
            if entry.isTracking {
                VStack(alignment: .trailing, spacing: 4) {
                    ForEach(FocusCategory.allCases.filter { $0 != .idle }, id: \.self) { cat in
                        Text(cat.rawValue)
                            .font(.system(size: 9, weight: .semibold, design: .monospaced))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(
                                cat == entry.category
                                    ? cat.color.opacity(0.2)
                                    : Color.clear
                            )
                            .foregroundStyle(
                                cat == entry.category
                                    ? cat.color
                                    : .secondary.opacity(0.4)
                            )
                            .cornerRadius(4)
                    }
                }
            }
        }
        .padding()
    }
}

// MARK: - Widget Family Dispatcher

struct FocusWidgetEntryView: View {
    @Environment(\.widgetFamily) var widgetFamily
    let entry: FocusEntry

    var body: some View {
        switch widgetFamily {
        case .systemMedium:
            FocusWidgetMediumView(entry: entry)
        default:
            FocusWidgetSmallView(entry: entry)
        }
    }
}

// MARK: - Widget Definition

struct FocusStatusWidget: Widget {
    let kind: String = "FocusStatusWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: FocusTimelineProvider()) { entry in
            if #available(macOS 14.0, *) {
                FocusWidgetEntryView(entry: entry)
                    .containerBackground(for: .widget) {
                        Color(.windowBackgroundColor)
                    }
            } else {
                FocusWidgetSmallView(entry: entry)
                    .padding()
                    .background(Color(.windowBackgroundColor))
            }
        }
        .configurationDisplayName("Focus Status")
        .description("Shows your current timewarrior focus category and elapsed time.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

// MARK: - Previews

#if DEBUG
#Preview("Small - Tracking", as: .systemSmall) {
    FocusStatusWidget()
} timeline: {
    FocusEntry(date: .now, category: .work, elapsed: "01:23:45", isTracking: true)
    FocusEntry(date: .now, category: .learning, elapsed: "00:45:12", isTracking: true)
}

#Preview("Small - Idle", as: .systemSmall) {
    FocusStatusWidget()
} timeline: {
    FocusEntry(date: .now, category: .idle, elapsed: "--:--:--", isTracking: false)
}

#Preview("Medium - Tracking", as: .systemMedium) {
    FocusStatusWidget()
} timeline: {
    FocusEntry(date: .now, category: .linux, elapsed: "02:15:30", isTracking: true)
    FocusEntry(date: .now, category: .waste, elapsed: "00:10:05", isTracking: true)
}
#endif

