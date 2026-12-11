# Nocturne

Nocturne is a native SwiftUI reading app for iPhone and iPad, designed around a Dark Academia library aesthetic. It targets iOS 17 and keeps imported books on-device for offline reading.

## Current app capabilities

- Five-tab navigation: Library, Discover, Import, Search, Settings.
- Animated first-launch “Welcome to Nocturne” introduction.
- Library shelves for Favorites, Continue Reading, Recently Added, and reading progress.
- Persistent local library with EPUB, PDF, TXT, CBZ, CBR, and ZIP file import.
- EPUB reader with chapter navigation, table of contents, font size, typeface, page color, and scroll/page-column modes.
- PDF reader with continuous or single-page navigation and saved page progress.
- TXT reader with saved font size, typeface, page color, scroll/page mode, and reading progress.
- CBZ and CBR comic readers with image ordering, swipe navigation, pinch zoom, and saved page progress.
- Continue Reading and library search.
- Private books hidden from the normal library and excluded from reading history/progress.
- Seasonal palettes with automatic calendar selection and manual theme override.
- Light, dark, and system appearance choices.
- Storage view with per-book sizes, individual removal, and Remove All Downloads.
- Local backups containing library metadata and actual book files, with ZIP export/share and ZIP restore.
- Catalog discovery based on the root `sources.json` registry.
- OPDS 1 Atom and OPDS 2 JSON publication parsing.
- Provider search-template discovery for OPDS feeds, with a Project Gutenberg search endpoint fallback.
- Direct acquisition downloads from supported OPDS entries into the offline library.
- Discovery filters common manga, manhwa, manhua, webtoon, light-novel, and anime terms to keep the catalog focused on books and Western comics.

## Format notes

- EPUB uses ZIPFoundation to unpack the publication and render its spine documents in WKWebView.
- CBZ uses ZIPFoundation to extract image pages.
- CBR uses Unrar.swift / UnRAR for read-only RAR extraction. Encrypted CBR files and multi-volume RAR sets are not supported yet.
- ZIP is retained as an import/preview format; it is not automatically treated as an EPUB or comic.
- Reader typography is meaningful for reflowable TXT and EPUB. PDF keeps its document typography, and comic pages remain images.

## Backup notes

Backups include the metadata manifest and copies of each book file. They can be exported as a ZIP using the iOS share sheet and restored from a selected backup ZIP. A backup stored only inside the app container is lost if the app is deleted; export it to Files or another destination to keep an off-device copy.

## Build

Open `Nocturne.xcodeproj` in Xcode and build the Nocturne scheme for an iOS 17+ device or simulator.

GitHub Actions is intentionally **manual-trigger only**. From the Actions tab, run **Nocturne iOS IPA** to build an unsigned device IPA and upload it as the `Nocturne-unsigned-IPA` artifact. The IPA must be signed with a sideloading tool or a developer certificate before installation.

## Known next-stage work

- Catalog downloads and provider search behavior are implemented for supported OPDS acquisition/search links, but still need end-to-end verification against each live provider. Some catalogs expose navigation feeds, controlled lending, or unsupported search behavior rather than direct downloads.
- EPUB table-of-contents labels currently fall back to chapter filenames for some publications.
- CBR password entry and multi-volume archives remain unsupported.
- Backups are manual; automatic scheduled backup is not included.
- Device testing is still required for EPUB, CBZ, CBR, PDF, TXT, and backup restore.
