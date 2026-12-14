# NOIR OS Live

An animated desktop for Apple Silicon Macs. NOIR draws live CPU, memory, network and chip temperature readings, plus optional local weather, behind desktop icons. Choose from four themes and control the animation from the menu bar.

> NOIR OS Live is a macOS app, not an operating system.

## Themes

| Emerald | Amber |
|---|---|
| ![Emerald theme](Screenshots/emerald.gif) | ![Amber theme](Screenshots/amber.gif) |
| **Blue** | **Red** |
| ![Blue theme](Screenshots/blue.gif) | ![Red theme](Screenshots/red.gif) |

## Why I built it

NOIR OS Live is my first software project. The name **NOIR** comes from a character in *Welcome to the Game II*. I wanted my Mac desktop to feel alive instead of sitting behind a static wallpaper. I designed the interface myself and built it with AI assistance while learning Swift and macOS development.

## Install

You need an Apple Silicon Mac, macOS 14 or later, and Apple Command Line Tools (`xcode-select --install`).

1. Download the source code and review `build.sh`.
2. In Terminal, open the project folder and run `zsh build.sh`.
3. Open the app at the path printed by the script. For regular use, copy it to `/Applications` before opening it.

The build uses the local Apple toolchain, downloads no dependencies and needs no administrator rights or SIP changes. It ad hoc signs the app for your own Mac; this repository does not provide a prebuilt binary. macOS may ask you to confirm opening the locally built app.

To start NOIR at login, add the copy in `/Applications` under **System Settings → General → Login Items & Extensions → Open at Login**. The default build location is temporary and macOS may remove it. To choose another output directory, run `NOIR_BUILD_DIR=/path/to/output zsh build.sh`.

## Use

Click **◈** in the menu bar.

| Option | What it does |
|---|---|
| Show Movable Preview | Open a resizable preview window |
| Use Desktop Background | Return to the desktop display |
| Display Selection | Choose which screens show NOIR |
| Settings… | Change weather, units, theme, animation speed, battery pause and extra metrics |
| Pause Animation | Freeze or resume the motion |
| Show Desktop Shortcuts | Show Finder (`/Applications`), Terminal and Activity Monitor buttons |
| Show Chip Temperature | Turn the temperature reading on or off |
| Refresh Weather | Request a weather update, subject to the current retry delay |

NOIR pauses animation on windows macOS marks as fully covered or hidden. A visible desktop on another display continues running. The three desktop shortcuts hide while another app is frontmost. By default NOIR uses an external display if one is connected, otherwise the main display. If a selected display is disconnected, it falls back to the main display.

## Privacy

- System metrics stay on your Mac. NOIR has no account, analytics, updater, listening server or connection to the developer.
- Optional weather is the app's only outgoing network request. It sends coordinates rounded to one decimal place (roughly city scale) to `api.open-meteo.com` over HTTPS. Open-Meteo also sees your IP address.
- Turn Weather off or deny location permission to avoid sending a weather request. macOS may have its own network behavior outside this app.
- Preferences are stored locally in macOS user defaults. See [SECURITY.md](SECURITY.md) for the exact keys, permissions and limitations.

## Development

Run `zsh test.sh` for tests and `zsh build.sh` to build the app. GitHub Actions runs tests, builds and signature checks on macOS 15 (Apple Silicon); macOS 14 compatibility needs separate manual verification. See [TESTING.md](TESTING.md), [CONTRIBUTING.md](CONTRIBUTING.md) and [ROADMAP.md](ROADMAP.md). The configured [CodeQL workflow](.github/workflows/codeql.yml) is not an independent security audit.

Chip temperature uses an undocumented Apple interface. It may show a dash or stop working after a macOS update; you can turn it off from the menu.

## Performance

In one preliminary test on an M5 Pro MacBook Pro, the installed V1.1.0 app used an average of 0.86% of one CPU core with the built-in display and 1.21% with all displays selected. Background work was not controlled, so these results are not a performance or battery-life guarantee. See [PERFORMANCE.md](PERFORMANCE.md) for memory results and limitations.

## License and distribution

NOIR OS Live is currently distributed as source. The locally built app is ad hoc signed and is not a notarized public binary. Code and documentation are [MIT licensed](LICENSE); the icon has [separate terms](Assets/README.md).
