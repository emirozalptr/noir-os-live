# Roadmap

NOIR OS Live is a local-first macOS desktop display. Future features must document any new permission, destination, or stored preference in `README.md` and `SECURITY.md`.

## V1.0.0 — Source release candidate

- [x] MIT license for code and a separate artwork permission
- [x] Location entitlement, clear privacy wording about the IP address, English menus, owner bundle identifier
- [x] No decorative security-status claim
- [x] Separate Swift source files, settings for weather/units/refresh/display, temperature toggle
- [x] Focused tests for weather parsing and network rates
- [x] App Sandbox with outgoing network and location entitlements
- [ ] Hands-on verification of the current build on a Mac, including location, sandbox behavior, display transitions, and Settings
- [ ] Actual current-version screenshots for README
- [ ] Repository security settings and a `v1.1.0` source tag after owner review

## V1.1 — Local customization

- [x] Themes: emerald, amber, blue, red
- [x] Slow/Normal/Fast animation and optional pause on battery
- [x] Optional disk, battery, and uptime metrics
- [x] Toggle for the three desktop shortcuts

## Later releases

- [ ] GPU metrics and finer animation intensity controls
- [ ] User-selected application shortcuts, with explicit user choice and a security review
- [ ] Developer ID signing, notarization, and a separately reviewed `.dmg` release
- [ ] More compatibility and regression tests

Unchecked items are plans, not features in V1.1.
