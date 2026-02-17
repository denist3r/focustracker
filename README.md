# FocusTracker

A macOS menu bar app that displays your current [timewarrior](https://timewarrior.net/) focus category and elapsed time.

Shows status like **WORK 01:23:45** or **IDLE** right in the menu bar — no windows, no Dock icon, just a glanceable status.

## Features

- Menu bar status text with category + elapsed time
- Polls `timew` every 30 seconds
- SF Symbols icon per category (work, learning, linux, waste, idle)
- Includes a WidgetKit desktop widget for macOS Sonoma+

## Categories

| Category | Icon |
|----------|------|
| WORK | laptopcomputer |
| LEARNING | book.fill |
| LINUX | terminal.fill |
| WASTE | flame.fill |
| IDLE | moon.zzz.fill |

## Requirements

- macOS 13+ (Ventura)
- [timewarrior](https://timewarrior.net/) installed (`brew install timewarrior`)

## Building

```bash
xcodebuild -scheme FocusTracker -destination 'platform=macOS' build
```

---

This project was fully vibecoded 🫦
