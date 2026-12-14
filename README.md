# NOIR OS Live

NOIR OS Live is a local-first animated desktop companion for Apple Silicon Macs. V1.1 adds four color themes, animation controls, and optional local metrics. It places an animated interface behind desktop icons, with CPU, memory, 64-bit interface network activity, chip temperature (when available), and optional local weather. It is an application, not an operating system.

## Themes

### Emerald
![Emerald theme](Screenshots/emerald.gif)

### Amber
![Amber theme](Screenshots/amber.gif)

### Blue
![Blue theme](Screenshots/blue.gif)

### Red
![Red theme](Screenshots/red.gif)

## About the project

NOIR OS Live is my first software project. The name **NOIR** is inspired by a character from *Welcome to the Game II*—I wanted my Mac desktop to carry a bit of that live, atmospheric feel instead of sitting behind a static wallpaper, which is how the radar and system telemetry layout came together. I designed the interface myself and built it with AI assistance as a way to learn Swift and macOS development, refining the themes, shortcut toggles, and battery controls through everyday use on my own Mac.

## Requirements and installation

- macOS 14 or later on Apple Silicon, with Apple Command Line Tools (`xcode-select --install`).
- Download the **source code** from this repository. Review `build.sh` and the source before running it.
- In Terminal, open the extracted project directory and run `zsh build.sh`.
- Open the app at the path printed by the build script (normally under your Mac's temporary directory), or copy it to `/Applications` with Finder. macOS may ask you to confirm opening a locally built app. The build is ad hoc signed for your own Mac; no prebuilt executable is distributed here.
- For automatic launch, add the app in **System Settings → General → Login Items & Extensions → Open at Login**.

The build uses the local Apple toolchain and system frameworks; it downloads no dependencies and requires no administrator privileges or SIP changes. `NOIR_BUILD_DIR=/path/to/output zsh build.sh` changes the output directory. Copy the app to `/Applications` before enabling automatic launch, since temporary files may be removed by macOS.

## Use

The menu bar `◈` item controls preview, display selection, animation, chip temperature sampling, weather refresh, desktop shortcut visibility, and quit. Chip temperature is enabled by default; turning it off prevents calls to the undocumented IOHID interface. This setting is saved locally. Automatic display selection uses the built-in display until an external display is connected. A disconnected selected display temporarily falls back to the main display. The three shortcuts open the system Terminal, Activity Monitor, or `/Applications` in Finder.

The `APPLE SILICON` footer identifies the target Mac platform; it does not indicate a security status. Settings lets you turn weather off, select Celsius or Fahrenheit, set the weather refresh interval (30 minutes by default, selectable from 5 to 120 minutes), and select the display. Closing and reopening Settings rebuilds its display list from the currently connected screens and restores the current choices. Theme (`NOIRTheme`, Emerald by default), desktop shortcuts (`NOIRShortcutsEnabled`, on by default), animation speed (`NOIRAnimationSpeed`, Normal by default), pause on battery (`NOIRPauseOnBattery`, off by default), and extra metrics (`NOIRExtraMetrics`, on by default) are also stored in macOS user defaults. Settings offers Amber, Blue, and Red themes plus Slow and Fast animation. Extra metrics show local disk usage, battery level and charging state when a battery exists, and system uptime. Weather is on by default. NOIR pauses animations per window when that window is fully covered or not visible; a visible desktop on another display continues animating and refreshing metrics. When another app is in front, the three clickable header shortcuts hide; they return when NOIR or Finder is active. The shortcuts sit above desktop icons but below normal application windows and do not follow full-screen Spaces.

## Privacy and network behavior

System metrics are read locally. The app has **no listening server, remote-control feature, account, login, update service, analytics, or connection to the developer**. It does not install a background agent. The optional weather feature asks macOS for location permission, rounds latitude and longitude to one decimal place (roughly city scale), and sends those rounded coordinates to `https://api.open-meteo.com/v1/forecast` at the selected interval (30 minutes by default; 5–120 minutes). Failed requests wait 1, then 5, then 15 minutes (capped at 15) before another attempt. Denied location stays `LOCATION OFF`. Open-Meteo also receives the network request's IP address, which can reveal an approximate location. This is an outgoing request to a third party, subject to its service and privacy practices. Deny location permission or block network access to omit weather. The exact location is not intentionally sent by this app.

The V1.1 controls add no network destination, listening port, third-party dependency, or sandbox entitlement. Battery and disk measurements are read locally. The weather session is ephemeral, without cookies or a persistent cache. It rejects redirects and accepts only a small valid response from the expected host. Display, weather, temperature unit, refresh interval, and thermal sampling preferences are stored locally in macOS user defaults. macOS itself may have separate diagnostics or network behavior outside this project's control. See [SECURITY.md](SECURITY.md) for the trust model and reporting guidance.

## Build and verification

`build.sh` compiles `Thermal.c`, `Power.c`, and the Swift source files, generates the icon from `Assets/NOIR-OS.png`, and ad hoc signs the output with the hardened runtime and the App Sandbox, outgoing network, and location entitlements in `NOIR.entitlements`. The preview redraws its radar and waves when resized, and the menu shortcuts stay inside each display’s visible area. `test.sh` covers parsing, rate calculations, response validation and a thermal smoke check. GitHub Actions runs the tests, build, and signature verification on macOS 15 (Apple Silicon). A separate [CodeQL workflow](.github/workflows/codeql.yml) is configured to analyze Swift and C using the actual build script on macOS 15, on pushes and pull requests to main and weekly. See [Actions](https://github.com/emirozalptr/noir-os-live/actions) for current results; a configured scan is not proof of security. Compatibility with macOS 14 requires separate manual verification. Check `TESTING.md` for reproducible performance measurements and manual validation, including the actual macOS location permission prompt. The chip reading uses undocumented Apple IOHID symbols, so it may be unavailable on some models or after system updates; a dash is expected in that case. Changes to Apple's private API could also cause a crash; report this if observed.

## Performance

In a preliminary local test of the installed V1.1.0 app on an M5 Pro MacBook Pro, mean process CPU usage was 0.86% of one core with the built-in display and 1.21% with all displays selected. These are sampled results from one device under a non-controlled background workload, not guaranteed performance or battery-life figures. See [PERFORMANCE.md](PERFORMANCE.md) for memory results, methodology and limitations.

## Distribution

I currently distribute NOIR OS Live as source code. The locally produced app is not a notarized public binary. For a future binary release, I plan to use Developer ID signing and Apple's notarization process. Code and documentation are MIT licensed (see `LICENSE`). The icon is excluded; see `Assets/README.md` for its separate permission.
