# Chớp for Mac

[Tiếng Việt](../README.md) · [macOS 1.5.5](https://github.com/lekkmphi/Chop-macOS/releases/tag/v1.5.5) · [Windows 1.5.5](https://github.com/lekkmphi/Chop-macOS/releases/tag/v1.5.5)

Chớp is a menu bar screenshot editor for Apple Silicon Macs running macOS 14 or later. It captures still images, stitches scrolling content, recognizes text and QR codes, and exports PNG, JPEG or PDF files.

## Install and switch to English

1. Save any open edits and quit earlier copies. Install **Chop-1.5.5-macOS.pkg** or unzip **Chop-macOS.zip** and drag **Chop.app** into Applications.
2. Open the app from Applications. Click **Cài đặt…** or press Command-comma. Select **Ngôn ngữ → English**. The selection applies immediately and persists between launches.
3. Allow screen capture under **System Settings → Privacy & Security → Screen & System Audio Recording** when prompted. Reopen Chớp if requested. You can edit an existing file without screen capture access.
4. Check **Settings → Open at Login**. Chớp requests login registration on first launch. Closing the panel leaves the menu bar icon available.

The installer is unsigned. The app is ad hoc signed and has not been notarized. Verify downloads against the release checksums. To build locally, install Xcode Command Line Tools and run `bash build.sh` in the repository root.

Choose **About Us** in the Chớp menu or control panel to check the version and build number. Select **View on GitHub** to open the project in your default browser. Click **Copy version info** to share these details, then press Escape or click **Done** to close the window.

## Capture, edit and share

| Shortcut | Action |
| --- | --- |
| Shift-Command-1 | Capture the main display |
| Shift-Command-2 | Drag to select an area. Press Escape to cancel. |
| Control-Option-Command-O | Select an area to copy text or QR content. A checkmark appears in the menu bar for 1.2 seconds. Press Command-V to paste immediately. |
| Command-S | Save PNG |
| Command-C | Copy the current image and close the editor by default |
| Command-V | Paste an overlay, then drag to position it |
| Command-Z / Shift-Command-Z | Undo / redo |
| Command-plus / minus / 0 | Zoom in / out / fit |

In **Settings**, click a shortcut field and press a letter or digit with Command, Control or Option. Shift is optional. Use × to clear, or **Restore Defaults** to restore the three capture shortcuts. A red shortcut indicates a conflict. macOS normally reserves Shift-Command-3.

Start with A for arrows, T for text, N for counters, C to crop or Z to redact. Hover over tools for more shortcuts. In version 1.3, press V to select and move an annotation. Drag the handles to resize a shape or reposition an arrow tip. Double-click a text label to edit it. Command-D duplicates the selection and Delete removes it. Cropping, pixel effects and image transformations flatten existing annotations. Undo restores the previous state.

After drawing a crop rectangle, drag its corners or move the selection. Return commits the crop and Escape cancels it. Copy and Export use the selected area while the preview is visible. Save before closing because there is no draft recovery. To keep working after copying, clear **Close the window after copying an image** in Settings.

## Inline text in version 1.4

Press **T**, click the image and type. Use **Shift-Return** for a new line, **Return** to finish and **Escape** to cancel the edit. Choose a typeface, color and bold weight. Use the minus or plus controls, or enter a font size from 8 to 256 pixels and press Return. Formatting applies to the entire label.

Click an existing label with T or double-click it with V to edit it. When typing, Command-C copies selected text. Finish editing or click **Copy** to copy the image.

## Scrolling capture

Select only moving content, excluding fixed headers and animated areas. Scroll down slowly with about two thirds of the previous view still visible. Use **Stop and Stitch** in the menu bar. If the app asks you to scroll back, return to the last matching section. Inspect joins before sharing.

Auto-scroll is optional and requires Accessibility permission. It stops after three consecutive stationary samples. Split very long pages into shorter captures to stay below the 60-megapixel limit.

## Privacy

Chớp processes images locally. Capture uses a temporary PNG that the app attempts to delete after reading. Clipboard managers may retain copied content. Use opaque redaction for sensitive details and inspect exported files before sharing.

## License

Copyright © 2026 Lê Kim Phi. The original Chớp code and documentation for macOS and Windows are available under the [MIT License](../LICENSE). You may use, modify, distribute and sell the software. Include the copyright and permission notices in all copies or substantial portions of the software. The software is provided as is, without warranty.

Third-party components retain their own licenses. See the [Lucide license](../Windows/ui/lucide-license.txt), [OCR notices](../Windows/ui/ocr/NOTICE) and `THIRD-PARTY.txt` in the Windows distribution.
