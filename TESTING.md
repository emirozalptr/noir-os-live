# Release checks

- MacBook only: launch from `/Applications`; confirm the desktop layer remains behind icons and the three header shortcuts respond to actual mouse clicks.
- Connect and disconnect the intended external monitor. Confirm NOIR moves to it and the MacBook keeps its regular wallpaper; reconnect after sleep and display arrangement changes.
- From `◈ → Display Selection`, select the main screen, one named external screen, every external screen, and every screen. Confirm only the intended desktops show NOIR, the shortcut buttons work on each, a disconnected chosen screen falls back to the main screen, and the choice survives a relaunch.
- With NOIR on two displays, bring a full-screen app to the foreground on one display. Confirm FINDER / TERMINAL / ACTIVITY hide and the visible NOIR desktop on the other display keeps moving. Because the desktop window uses `canJoinAllSpaces`, macOS may not mark it occluded under a full-screen Space; use Pause on battery or Pause Animation to save power when needed.
- Confirm CPU, RAM, network rates and CHIP temperature are plausible against Activity Monitor and available hardware telemetry; a dash is acceptable if the private sensor is unavailable.
- Confirm macOS prompts for location permission and weather works after allowing location, after denying location, without network access, and after moving to a different city. The exact location must not appear in a request or log.
- Use Reduced Motion and Pause Animation; check power and memory in Activity Monitor over an extended session and after closing the optional preview.
- Log out and back in to verify the Login Item starts the installed app exactly once; remove it in System Settings to verify the opt-out.
- On a clean Mac, check Gatekeeper behavior with the distribution artifact. Do not distribute an ad hoc signed binary as a notarized release.
- Open Settings; toggle weather off and confirm no weather update, then test °C/°F, each refresh interval, and display selection. Relaunch and confirm preferences persist.
- Close Settings, connect or disconnect a display, then reopen Settings. Confirm the display list and selected choice reflect the current state.
- Toggle chip temperature off and confirm the display shows a dash; leave it off across relaunch and verify the setting persists.
- Verify the signed app entitlements include App Sandbox, outgoing network, and location. Check system logs for sandbox denials affecting CPU, RAM, network, location, or display behavior.
- With weather temporarily unavailable, confirm retries wait approximately 1, 5, then 15 minutes, and denied location remains `LOCATION OFF`.
- Bring a normal app window to the foreground. Confirm animations and two-second telemetry refresh continue on any visible part of the NOIR desktop, while a fully covered NOIR window pauses. Return to Finder or NOIR and confirm covered animations resume when visible.
- Bring Windows App or another full-screen/remote-desktop app to the foreground; confirm FINDER, TERMINAL, and ACTIVITY disappear and do not reappear until returning to Finder or NOIR.
- Resize the preview from small to large and back; check that the radar and three waves stay aligned and no animation layers accumulate.
- Verify long network rate values and the right-aligned `APPLE SILICON` footer remain visible.
- Check the header shortcuts on built-in and external displays with different menu bar, Dock, and notch arrangements.
- Close the preview using the red window control and reopen it; confirm one preview and normal desktop mode after closing.
- Quit and relaunch repeatedly; check for stale timers, duplicate menu items, or retained preview windows.
- With the new build, open Windows App on the same display and switch to its remote desktop. Confirm the three shortcuts stay behind its window and do not follow its full-screen Space; return to Finder and confirm they are clickable again.
- Switch among Emerald, Amber, Blue, and Red; confirm the view, animated layers, and three shortcut labels change immediately and persist after relaunch.
- Hide desktop shortcuts from Settings and the menu; confirm both controls stay in sync and the shortcuts remain hidden when another app is frontmost.
- Compare Slow, Normal, and Fast animation; enable pause on battery, unplug a MacBook, and confirm animation pauses and resumes on external power.
- Toggle extra metrics; check disk percentage/free space, battery/charging state, and uptime. On a desktop Mac, battery should be omitted.

## Performance baseline (manual, results not yet recorded)

Use the same Mac, macOS version, display resolution/refresh rate, power source, theme and weather settings for comparisons. Record the tested commit, hardware, display count and background workload. Allow two minutes to settle, then observe each condition for at least five minutes in Activity Monitor.

- Baseline: quit NOIR; record system CPU, memory pressure and energy impact.
- Normal: launch NOIR with one visible desktop at Normal speed; record process CPU (% of one core), memory (MB), energy impact and GPU time if available.
- Paused: pause animation and repeat under otherwise identical conditions.
- Covered: cover the desktop with a normal window and repeat; note whether macOS reports occlusion.
- Optional: repeat with multiple displays, preview open, and pause on battery enabled. Check memory again after closing preview and after a longer session.

Record typical and peak values and distinguish process measurements from whole-system measurements. Energy Impact is a relative indicator, not watts or battery life. Do not infer GPU utilization from CPU measurements. No benchmark results are claimed until these checks are performed on real hardware.
