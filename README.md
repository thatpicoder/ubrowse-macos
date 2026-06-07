# UBrowse Explorer — macOS Port

macOS port of **UBrowse Explorer 1.1** (originally a Win32/WebView2 C++ browser).  
Rewritten in **Swift + AppKit + WKWebView**, targeting macOS 12.0+.

---

## Requirements

- macOS 12.0 (Monterey) or later
- Xcode 14 or later
- Apple Developer account (free tier is fine for local builds)

---

## Building

1. Open `UBrowse.xcodeproj` in Xcode
2. Select your development team in **Signing & Capabilities** (Target → UBrowse → Signing & Capabilities)
3. Press **⌘R** to build and run

No external dependencies — only Apple system frameworks (`Cocoa`, `WebKit`).

---

## File Map (Win32 → macOS)

| Win32 source | macOS equivalent | Notes |
|---|---|---|
| `WinMain` + `WndProc` | `BrowserWindowController.swift` | Window creation, event handling |
| `struct BrowserTab` | `BrowserTab.swift` | WKWebView wrapping navigation delegate |
| `SettingsWndProc` | `SettingsWindowController.swift` | Settings window |
| `LoadSettings` / `SaveSettings` | `Settings.swift` | Config stored in `~/Library/Application Support/UBrowse/config.conf` |
| `FLAPPY_BIRD_HTML` | `FlappyBird.swift` | Identical HTML, same `ubrowse://flap` trigger |
| `WebResourceRequested` domain blocking | `AdBlocker.swift` (`WKContentRuleList`) | Same domain list |
| `AddScriptToExecuteOnDocumentCreated` (YT skipper) | `AdBlocker.swift` (`WKUserScript`) | Identical JS |
| `extensions/` .js loading | `Settings.swift` → `loadExtensionScripts()` | Stored in App Support |
| `DwmSetWindowAttribute` dark mode | `NSApp.appearance = .darkAqua` | One line on macOS |
| `RegisterHotKey` (easter egg) | `NSEvent.addLocalMonitorForEvents` | ⌘⇧⌥F5 |
| `MultiByteToWideChar` / `std::wstring` | Native `String` (UTF-8) | Not needed on macOS |
| `#pragma comment(lib, ...)` | Xcode "Link Binary With Libraries" | Handled by build system |

---

## Extensions

Drop `.js` files into:
```
~/Library/Application Support/UBrowse/extensions/
```
They are injected via `WKUserScript` at document start, exactly as in the Win32 version.

## uBlock Origin

WKWebView does **not** support loading full Chrome/Edge extensions.  
Ad blocking is handled instead by `WKContentRuleList` (Apple's native content blocking API) using the same domain blocklist as the original, plus the YouTube ad-skip JS injection.

If you want richer blocking, convert a uBlock Origin filter list to the  
[WebKit Content Blocker JSON format](https://webkit.org/blog/3476/content-blockers-first-look/) and add it in `AdBlocker.swift`.

---

## Easter Egg

**⌘ + ⇧ + ⌥ + F5** (was Ctrl+Shift+Alt+F5 on Windows)

---

## Known Differences from Win32 Version

| Feature | Win32 | macOS |
|---|---|---|
| Web engine | WebView2 (Chromium/Edge) | WKWebView (WebKit/Safari engine) |
| Chrome extension loading | Supported via `--load-extension` | Not supported; use WKContentRuleList |
| Tab control style | Native Win32 `TabCtrl` | `NSSegmentedControl` |
| Dark mode title bar | `DwmSetWindowAttribute` | `NSWindow.appearance` |
| Config location | `config.conf` next to .exe | `~/Library/Application Support/UBrowse/config.conf` |
| Extensions location | `extensions/` next to .exe | `~/Library/Application Support/UBrowse/extensions/` |
