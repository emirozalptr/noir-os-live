# Security and privacy

## Scope

I designed NOIR OS Live to keep system metrics and preferences local, with an optional weather feature. This document explains its permissions, network behavior, limitations, and how to report security concerns.

NOIR OS Live runs as the current macOS user inside App Sandbox. It does not listen on a network port, accept remote commands, install a helper, or connect to the project author. Its only application-initiated network call is the optional HTTPS weather query to `api.open-meteo.com` containing rounded coordinates. The service also sees the request's IP address. It reads local system metrics and displays them on the Mac. It stores display, weather, unit, refresh interval, and chip temperature preferences in user defaults; macOS manages location permission. The sandbox entitlements allow outgoing network requests and location access subject to user permission, but grant no incoming network server permission. Manual testing across displays and macOS versions remains necessary.

The app opens only Apple's installed Terminal and Activity Monitor applications and the local `/Applications` folder when the user clicks a shortcut. Opening Terminal does not execute a shell command. No downloaded code or third-party runtime package is part of the build.

The `APPLE SILICON` footer is a platform label, not a security indicator or assurance.

Closing Settings discards its window and rebuilds the screen list on the next opening; it does not create another service or store additional data.

Failed weather or location requests use an in-memory 1/5/15-minute retry delay, capped at 15 minutes. No new network host or persistent retry history is introduced. Animation pauses for each fully covered or hidden window, while visible desktop windows on other displays continue animating and refreshing metrics. The shortcut windows hide when another app is frontmost. Weather follows its own interval and retry policy.

## Limitations

Source review and local tests reduce risk but cannot prove the absence of every vulnerability. A user's macOS, network, compiler, Open-Meteo service, and any changes made after download remain outside this repository's control. The application uses an undocumented Apple thermal API (disable it in the menu if it causes instability) and is ad hoc signed; this source package is not a notarized binary release.

## Before installing or redistributing

Review the source and `build.sh`; build from a trusted checkout. Do not publish local build output, credentials, `.DS_Store`, or personal configuration files. If you fork the project, audit your changes and dependencies. Deny location permission if you do not want even approximate coordinates sent to Open-Meteo.

## Reporting

If you discover a security vulnerability, please report it responsibly. If GitHub offers a **Report a vulnerability** button in the repository’s [Security tab](https://github.com/emirozalptr/noir-os-live/security), use it to submit a private report. If that option is unavailable, please open an issue requesting a private contact method without including vulnerability details, exploit code, or personal information. I appreciate responsible reports and will review them as availability permits.

The thermal interface initializes once and serializes sensor access; missing symbols, denied access, or unavailable readings produce a dash. Network counters use macOS 64-bit interface statistics. Resizing the preview rebuilds only its animation layers. Timers and notification observers are removed at termination, and a closed preview releases its view.

The three local application shortcuts sit below normal application windows and do not join all Spaces. They are also hidden when another application is foregrounded and reappear on the Finder desktop or in NOIR.

V1.1 stores only user-selected theme (`NOIRTheme`), shortcut visibility (`NOIRShortcutsEnabled`), animation speed (`NOIRAnimationSpeed`), battery pause (`NOIRPauseOnBattery`), and extra-metric visibility (`NOIRExtraMetrics`) in local user defaults. Disk, battery and uptime are local reads. The sandbox entitlements, sole weather destination, location rounding, redirect rejection, and ephemeral session are unchanged. There is no network listener or new permission.
