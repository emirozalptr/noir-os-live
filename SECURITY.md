# Security and privacy

NOIR OS Live reads system metrics locally. Optional weather uses approximate location. This page describes what the app sends, stores and can access.

## Network

The app's only outgoing network request is the optional HTTPS weather query to `api.open-meteo.com`. It sends latitude and longitude rounded to one decimal place (roughly city scale). Open-Meteo also sees the request's IP address. macOS and the network may have behavior outside this app's control.

The app has no listening server, remote-control feature, account, analytics, updater or connection to the project author. Weather refreshes every 30 minutes by default; the interval can be set from 5 to 120 minutes. It uses an ephemeral weather session, without cookies or a persistent response cache, rejects redirects and accepts only a limited valid response from the expected host. Failed requests use in-memory retry delays of 1, 5 and then 15 minutes, capped at 15.

Turn Weather off or deny location permission to avoid a weather request. The app does not intentionally send precise coordinates.

## Local preferences

Preferences are stored in macOS user defaults. Weather results and retry delays are not stored there.

| Key | Preference |
|---|---|
| `NOIRTheme` | Selected color theme |
| `NOIRShortcutsEnabled` | Desktop shortcut visibility |
| `NOIRAnimationSpeed` | Animation speed |
| `NOIRPauseOnBattery` | Pause animation on battery |
| `NOIRExtraMetrics` | Extra metric visibility |
| `NOIRThermalEnabled` | Chip temperature reading |
| `NOIRDisplaySelection` | Selected display mode or screen name |
| `NOIRSettingsWeather` | Weather enabled |
| `NOIRSettingsFahrenheit` | Temperature unit |
| `NOIRSettingsMinutes` | Weather refresh interval |

macOS manages location permission. CPU, memory, network, disk, battery, uptime and chip temperature readings stay on the Mac.

## Permissions and local actions

The app runs as the current user in App Sandbox. Its entitlements allow outgoing network requests and location access subject to macOS permission. They do not grant incoming network server access. The app has no helper process.

The three desktop shortcuts open Apple's installed Terminal and Activity Monitor apps or the local `/Applications` folder. Opening Terminal does not run a shell command. The `APPLE SILICON` footer identifies the target platform; it is not a security indicator.

The build uses the local Apple toolchain and system frameworks. It downloads no dependency. The locally built app is ad hoc signed, not a notarized public binary.

## Limitations

Chip temperature uses an undocumented Apple interface. It may be unavailable or become unstable after a macOS update; you can turn it off from the menu. Source review, tests and configured CodeQL analysis cannot prove the absence of vulnerabilities. Check the repository's Actions and Security tabs for actual results. macOS 14 and multi-display behavior still require hands-on verification.

Review the source and `build.sh` before installing or redistributing. If you fork the project, review your changes and avoid including credentials, personal configuration or local build outputs.

## Reporting a vulnerability

If GitHub offers **Report a vulnerability** in the repository's [Security tab](https://github.com/emirozalptr/noir-os-live/security), use it for a private report. Otherwise, open an issue requesting a private contact method without posting vulnerability details, exploit code or personal information.
