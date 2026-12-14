# Roadmap

This is my development roadmap for NOIR OS Live. I aim to keep the app local-first and document any new permissions, network destinations, or stored preferences.

## V1.0 — Foundations

- [x] MIT license for code and a separate artwork permission
- [x] Location entitlement, clear privacy wording about the IP address, English menus, owner bundle identifier
- [x] No decorative security-status claim
- [x] Separate Swift source files, settings for weather/units/refresh/display, temperature toggle
- [x] Focused tests for weather parsing and network rates
- [x] App Sandbox with outgoing network and location entitlements

## V1.1 — Local customization

- [x] Themes: emerald, amber, blue, red
- [x] Slow/Normal/Fast animation and optional pause on battery
- [x] Optional disk, battery, and uptime metrics
- [x] Toggle for the three desktop shortcuts
- [x] Animated theme previews in the README

## Ongoing maintenance

- [ ] Continue hands-on verification across macOS versions and displays, including location, sandbox behavior, and Settings
- [ ] Review repository security settings and release tagging

## Later releases

- [ ] GPU metrics and finer animation intensity controls
- [ ] User-selected application shortcuts, with explicit user choice and a security review
- [ ] Developer ID signing, notarization, and a separately reviewed `.dmg` release
- [ ] More compatibility and regression tests

Unchecked items are planned work, not features currently available.
