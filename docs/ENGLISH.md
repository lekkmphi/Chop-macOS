# Chớp for Mac

[Tiếng Việt](../README.md) · [Download v1.2](https://github.com/lekkmphi/Chop-macOS/releases/tag/v1.2)

Chớp is a menu bar screenshot editor for Apple Silicon Macs running macOS 14 or later. It captures still images, stitches scrolling content, recognizes text and QR codes, and exports PNG, JPEG or PDF files.

## Install and switch to English

1. Save any open edits and quit earlier copies. Install **Chop-1.2-macOS.pkg** or unzip **Chop-macOS.zip** and drag **Chop.app** into Applications.
2. Open the app from Applications. Click **Cài đặt…** or press Command-comma. Select **Ngôn ngữ → English**. The selection applies immediately and persists between launches.
3. Allow screen capture under **System Settings → Privacy & Security → Screen & System Audio Recording** when prompted. Reopen Chớp if requested. You can edit an existing file without screen capture access.
4. Check **Settings → Open at Login**. Chớp requests login registration on first launch. Closing the panel leaves the menu bar icon available.

The installer is unsigned. The app is ad hoc signed and has not been notarized. Verify downloads against the release checksums. To build locally, install Xcode Command Line Tools and run `bash build.sh` in the repository root.

## Capture, edit and share

| Shortcut | Action |
| --- | --- |
| Shift-Command-1 | Capture the main display |
| Shift-Command-2 | Drag to select an area. Press Escape to cancel. |
| Control-Option-Command-O | Select an area and copy recognized text or QR content |
| Command-S | Save PNG |
| Command-C | Copy the current image and close the editor by default |
| Command-V | Paste an overlay, then drag to position it |
| Command-Z / Shift-Command-Z | Undo / redo |
| Command-plus / minus / 0 | Zoom in / out / fit |

In **Settings**, click a shortcut field and press a letter or digit with Command, Control or Option. Shift is optional. Use × to clear, or **Restore Defaults** to restore the three capture shortcuts. A red shortcut indicates a conflict. macOS normally reserves Shift-Command-3.

Start with A for arrows, T for text, N for counters, C to crop or Z to redact. Hover over tools for more shortcuts. Annotations merge into the image after each action. Save before closing because there is no draft recovery. To keep working after copying, clear **Close the window after copying an image** in Settings.

## Scrolling capture

Select only moving content, excluding fixed headers and animated areas. Scroll down slowly with about two thirds of the previous view still visible. Use **Stop and Stitch** in the menu bar. If the app asks you to scroll back, return to the last matching section. Inspect joins before sharing.

Auto-scroll is optional and requires Accessibility permission. It stops after three consecutive stationary samples. Split very long pages into shorter captures to stay below the 60-megapixel limit.

## Privacy

Chớp processes images locally. Capture uses a temporary PNG that the app attempts to delete after reading. Clipboard managers may retain copied content. Use opaque redaction for sensitive details and inspect exported files before sharing.
