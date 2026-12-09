# Nocturne

A native SwiftUI reading app with a Dark Academia visual identity.

## Current development milestone

- SwiftUI iOS app scaffold
- Five-tab navigation: Library, Discover, Import, Search, Settings
- Dark Academia palette and bookshelf landing screen
- Remote source registry at `catalog/sources.json`
- Initial OPDS Atom feed parsing and catalog discovery
- File picker foundation for EPUB, PDF, TXT, and archive imports

## Build

Open `Nocturne.xcodeproj` in Xcode 15 or newer and build the Nocturne scheme for an iOS 17+ simulator or device.

The GitHub Actions workflow builds the simulator target on macOS.

## Important limitations in this first scaffold

The reader, persistent local library, downloads, bookmarks, private-reading storage, backups, and format-specific comic/archive readers are not implemented yet. Provider search currently supports the initial OPDS search URL convention and will need per-provider search-template parsing for broader compatibility. API-only providers such as Internet Archive need their own adapter or a configured generic JSON adapter.
