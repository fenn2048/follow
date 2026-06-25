# FollowReader

A beautiful macOS reading app with WeChat-style visual design.

## Features

### Library Management
- Grid view with book covers
- Drag & drop import (EPUB, PDF, TXT)
- Search by title
- Sort by: Last Read, Date Added, Title
- Delete books

### Reader
- **EPUB**: Full EPUB rendering with Readium
- **PDF**: Native PDFKit support
- **TXT**: Text file with pagination
- Click to turn pages (left/right zones)
- Single/Double page mode
- Day/Night theme
- Progress bar with percentage
- Table of Contents sidebar (EPUB/PDF)
- Page numbers
- Full screen mode
- Text search with highlights
- Reading position memory

### Notes & Highlights
- Highlight text with 5 preset colors
- Add notes to highlights
- Notes list grouped by book
- Search notes
- Export to Markdown/PDF

### Settings
- **Reading**: Font, size, line spacing, paragraph spacing, background color, text color
- **iCloud Sync**: Progress, notes, highlights, settings (individual toggles)
- **About**: Version, developer info, privacy policy

## Technical Stack

| Layer | Technology |
|-------|-----------|
| UI | SwiftUI + AppKit (macOS 12+) |
| Architecture | MVVM |
| Data | Core Data |
| Sync | CloudKit |
| EPUB | Readium Swift Toolkit |
| PDF | PDFKit |
| TXT | TextKit |
| Dependencies | Swift Package Manager |

## Requirements

- macOS 12 Monterey or later
- Xcode 14.0+
- Swift 5.7+

## Project Structure

```
FollowReader/
├── App/                    # App entry point
│   ├── FollowReaderApp.swift
│   └── AppState.swift
├── Core/                   # Core layer
│   ├── Models/            # Data models
│   ├── Persistence/       # Core Data + CloudKit
│   └── FileFormat/        # Format parsers
├── Features/              # Feature modules
│   ├── Library/           # Book library
│   ├── Reader/            # Reading views
│   ├── Notes/             # Notes management
│   └── Settings/          # App settings
├── Shared/                # Shared components
│   ├── Theme/            # Theme system
│   ├── Components/       # UI components
│   └── Extensions/       # Swift extensions
└── Resources/            # Assets, localization
```

## Setup

1. Clone the repository
2. Open `Package.swift` in Xcode
3. Build and run

For Xcode project:
1. Create a new macOS App project in Xcode
2. Copy the source files from `FollowReader/` directory
3. Add Readium dependency via SPM
4. Configure CloudKit container in Capabilities
5. Set minimum deployment target to macOS 12

## iCloud Sync

The app uses CloudKit for syncing. To enable:

1. Enable iCloud capability in Xcode
2. Create CloudKit container: `iCloud.com.followreader.app`
3. Enable CloudKit in entitlements
4. Configure sync options in Settings

## Localization

The app supports:
- English (en)
- Simplified Chinese (zh-Hans)

Localization files are in `Resources/*.lproj/`

## Privacy

- No account required
- All data stored locally
- iCloud sync is optional and user-controlled
- No analytics or tracking

## License

Copyright © 2024 FollowReader. All rights reserved.
