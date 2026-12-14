import AppKit
import CoreGraphics

final class NoirHeaderWindow: NSWindow {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate, NSWindowDelegate {
    private var previewWindow: NSWindow?
    private var settingsWindow: NSWindow?
    private let settingsPrefix = "NOIRSettings"
    private var desktopWindows: [CGDirectDisplayID:NSWindow] = [:]
    private var headerWindows: [CGDirectDisplayID:NSWindow] = [:]
    private var views: [NoirView] = []
    private let weather = WeatherService()
    private var metrics: Timer?
    private var weatherTimer: Timer?
    private var status: NSStatusItem?
    private var shortcutsMenuItem: NSMenuItem?
    private weak var settingsShortcutsToggle: NSButton?
    private var pausedByUser = false
    private var pausedByBackground = false
    private var pausedByBattery = false
    private var lastBatteryCheck = Date.distantPast
    private var showPreviewManually = false
    private var activeDisplayIDs = Set<CGDirectDisplayID>()
    private var displayMenu: NSMenu?
    private let displayPreferenceKey = "NOIRDisplaySelection"
    private let thermalPreferenceKey = "NOIRThermalEnabled"
    private var theme: NOIRTheme {
        get { .resolve(UserDefaults.standard.string(forKey:"NOIRTheme")) }
        set { UserDefaults.standard.set(newValue.rawValue, forKey:"NOIRTheme"); applyTheme() }
    }
    private var shortcutsEnabled: Bool {
        get { UserDefaults.standard.object(forKey:"NOIRShortcutsEnabled") as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey:"NOIRShortcutsEnabled"); updateAnimationState() }
    }
    private var animationSpeed: NOIRAnimationSpeed {
        get { .resolve(UserDefaults.standard.string(forKey:"NOIRAnimationSpeed")) }
        set {
            UserDefaults.standard.set(newValue.rawValue, forKey:"NOIRAnimationSpeed")
            for view in views { view.animationSpeed = newValue }
        }
    }
    private var pauseOnBattery: Bool {
        get { UserDefaults.standard.bool(forKey:"NOIRPauseOnBattery") }
        set {
            UserDefaults.standard.set(newValue, forKey:"NOIRPauseOnBattery")
            lastBatteryCheck = .distantPast
            updateAnimationState()
        }
    }
    private var extraMetricsEnabled: Bool {
        get { UserDefaults.standard.object(forKey:"NOIRExtraMetrics") as? Bool ?? true }
        set {
            UserDefaults.standard.set(newValue, forKey:"NOIRExtraMetrics")
            for view in views { view.extraMetricsEnabled = newValue }
        }
    }
    private func applyTheme() {
        for view in views { view.theme = theme }
        for window in headerWindows.values {
            for case let button as NSButton in window.contentView?.subviews ?? [] {
                let title = NSMutableAttributedString(attributedString:button.attributedTitle)
                title.addAttribute(.foregroundColor, value:theme.palette.accent, range:NSRange(location:0,length:title.length))
                button.attributedTitle = title
            }
        }
    }
    private var thermalEnabled: Bool {
        get { UserDefaults.standard.object(forKey:thermalPreferenceKey) as? Bool ?? true }
        set { UserDefaults.standard.set(newValue, forKey:thermalPreferenceKey) }
    }

    private var displaySelection: String {
        get { UserDefaults.standard.string(forKey:displayPreferenceKey) ?? "automatic" }
        set { UserDefaults.standard.set(newValue, forKey:displayPreferenceKey) }
    }

    private func displayID(_ screen: NSScreen) -> CGDirectDisplayID? {
        guard let number = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber else { return nil }
        return CGDirectDisplayID(number.uint32Value)
    }

    private func externalScreens() -> [NSScreen] {
        NSScreen.screens.filter { screen in
            guard let id = displayID(screen) else { return false }
            return CGDisplayIsBuiltin(id) == 0
        }
    }

    private func targetScreens() -> [NSScreen] {
        let screens = NSScreen.screens
        let main = screens.first { displayID($0) == CGMainDisplayID() } ?? screens.first
        let fallback = main.map { [$0] } ?? []
        let externals = externalScreens()
        switch displaySelection {
        case "main": return fallback
        case "allExternal": return externals.isEmpty ? fallback : externals
        case "all": return screens
        case let value where value.hasPrefix("screen:"):
            let name = String(value.dropFirst("screen:".count))
            return screens.first { $0.localizedName == name }.map { [$0] } ?? fallback
        default: return externals.first.map { [$0] } ?? fallback
        }
    }

    private func updateDisplayMenu() {
        guard let menu = displayMenu else { return }
        menu.removeAllItems()
        let selected = displaySelection
        for (title, value) in [
            ("Automatic — external, otherwise main", "automatic"),
            ("Show on main display", "main"),
            ("Show on all external displays", "allExternal"),
            ("Show on all displays", "all")
        ] {
            let item = NSMenuItem(title:title, action:#selector(selectDisplay(_:)), keyEquivalent:"")
            item.target = self
            item.representedObject = value
            item.state = selected == value ? .on : .off
            menu.addItem(item)
        }
        menu.addItem(.separator())
        for screen in NSScreen.screens {
            let value = "screen:" + screen.localizedName
            let kind = displayID(screen).map { CGDisplayIsBuiltin($0) != 0 } == true ? "Built-in" : "External"
            let item = NSMenuItem(title:"Only \(screen.localizedName) (\(kind))", action:#selector(selectDisplay(_:)), keyEquivalent:"")
            item.target = self
            item.representedObject = value
            item.state = selected == value ? .on : .off
            menu.addItem(item)
        }
    }

    func menuNeedsUpdate(_ menu: NSMenu) { updateDisplayMenu() }

    @objc private func selectDisplay(_ sender: NSMenuItem) {
        guard let value = sender.representedObject as? String else { return }
        displaySelection = value
        configureDisplays()
    }

    private func makePreview() {
        guard previewWindow == nil, let screen = NSScreen.main ?? NSScreen.screens.first else { return }
        let size = NSSize(width:min(1100,screen.visibleFrame.width-80), height:min(700,screen.visibleFrame.height-90))
        let frame = NSRect(x:screen.visibleFrame.midX-size.width/2, y:screen.visibleFrame.midY-size.height/2, width:size.width, height:size.height)
        let window = NSWindow(contentRect:frame, styleMask:[.titled,.closable,.miniaturizable,.resizable], backing:.buffered, defer:false)
        window.title = "NOIR OS Live — Preview"
        window.minSize = NSSize(width:900,height:580)
        window.isReleasedWhenClosed = false
        window.delegate = self
        window.backgroundColor = .black
        let view = NoirView(frame:NSRect(origin:.zero,size:size))
        view.theme = theme
        view.animationSpeed = animationSpeed
        view.extraMetricsEnabled = extraMetricsEnabled
        view.thermalEnabled = thermalEnabled
        view.weatherText = weather.summary
        view.autoresizingMask = [.width,.height]
        window.contentView = view
        view.startAnimations()
        previewWindow = window
        NotificationCenter.default.addObserver(self, selector:#selector(updateAnimationState), name:NSWindow.didChangeOcclusionStateNotification, object:window)
        views.append(view)
        view.refreshTelemetry()
    }

    private func closeDesktopWindow(id: CGDirectDisplayID) {
        if let window = desktopWindows.removeValue(forKey:id) {
            NotificationCenter.default.removeObserver(self, name:NSWindow.didChangeOcclusionStateNotification, object:window)
            if let view = window.contentView as? NoirView {
                view.layer?.removeAllAnimations()
                views.removeAll { $0 === view }
            }
            window.orderOut(nil)
            window.close()
        }
        if let window = headerWindows.removeValue(forKey:id) {
            window.orderOut(nil)
            window.close()
        }
        activeDisplayIDs.remove(id)
    }

    private func closePreviewWindow() {
        previewWindow?.orderOut(nil)
        previewWindow?.close()
    }

    private func configureHeader(on screen: NSScreen, id: CGDirectDisplayID) {
        if !shortcutsEnabled { headerWindows[id]?.orderOut(nil); return }
        let width: CGFloat = 308, height: CGFloat = 30
        let visible = screen.visibleFrame
        let x = max(visible.minX+12, min(screen.frame.maxX-42-width, visible.maxX-width-12))
        let y = max(visible.minY+8, min(screen.frame.maxY-height-8, visible.maxY-height-8))
        let frame = NSRect(x:x, y:y,
                           width:width, height:height)
        if headerWindows[id] == nil {
            let window = NoirHeaderWindow(contentRect:frame, styleMask:[.borderless], backing:.buffered, defer:false, screen:screen)
            window.isReleasedWhenClosed = false
            window.isOpaque = false
            window.backgroundColor = .clear
            window.hasShadow = false
            window.ignoresMouseEvents = false
            window.collectionBehavior = [.ignoresCycle]
            let buttons: [(String,String,CGFloat)] = [
                ("FINDER", "com.apple.finder", 76),
                ("TERMINAL", "com.apple.Terminal", 96),
                ("ACTIVITY", "com.apple.ActivityMonitor", 105)
            ]
            var x: CGFloat = 0
            for (title, bundle, buttonWidth) in buttons {
                let button = NSButton(frame:NSRect(x:x,y:0,width:buttonWidth,height:height))
                button.isBordered = false
                button.attributedTitle = NSAttributedString(string:title, attributes:[
                    .font:NSFont.monospacedSystemFont(ofSize:10, weight:.medium),
                    .foregroundColor:theme.palette.accent
                ])
                button.identifier = NSUserInterfaceItemIdentifier(bundle)
                button.toolTip = "Open \(title.capitalized)"
                button.target = self
                button.action = #selector(openQuickApp(_:))
                window.contentView?.addSubview(button)
                x += buttonWidth + 9
            }
            headerWindows[id] = window
        }
        headerWindows[id]?.setFrame(frame, display:true)
        headerWindows[id]?.level = NSWindow.Level(rawValue:Int(CGWindowLevelForKey(.desktopIconWindow)) + 1)
    }

    @objc private func openQuickApp(_ sender: NSButton) {
        guard let bundle = sender.identifier?.rawValue else { return }
        launch(bundle)
    }

    private func launch(_ bundle: String) {
        if bundle == "com.apple.finder" {
            NSWorkspace.shared.open(URL(fileURLWithPath:"/Applications", isDirectory:true))
            return
        }
        let path: String
        switch bundle {
        case "com.apple.Terminal": path = "/System/Applications/Utilities/Terminal.app"
        case "com.apple.ActivityMonitor": path = "/System/Applications/Utilities/Activity Monitor.app"
        default: return
        }
        let url = URL(fileURLWithPath:path, isDirectory:true)
        guard FileManager.default.fileExists(atPath:path) else { return }
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.activates = true
        NSWorkspace.shared.openApplication(at:url, configuration:configuration)
    }

    @objc private func openFinderMenu() { launch("com.apple.finder") }
    @objc private func openTerminalMenu() { launch("com.apple.Terminal") }
    @objc private func openActivityMenu() { launch("com.apple.ActivityMonitor") }

    private func configureDisplays() {
        let targets = targetScreens()
        let desiredIDs = Set(targets.compactMap { displayID($0) })
        for id in activeDisplayIDs.subtracting(desiredIDs) { closeDesktopWindow(id:id) }
        for screen in targets {
            guard let id = displayID(screen) else { continue }
            if let existing = desktopWindows[id], existing.frame.size != screen.frame.size {
                closeDesktopWindow(id:id)
            }
            if desktopWindows[id] == nil {
                let window = NSWindow(contentRect:screen.frame, styleMask:[.borderless], backing:.buffered, defer:false, screen:screen)
                window.isReleasedWhenClosed = false
                window.isOpaque = true
                window.backgroundColor = .black
                window.ignoresMouseEvents = true
                window.collectionBehavior = [.canJoinAllSpaces,.stationary,.ignoresCycle]
                let view = NoirView(frame:NSRect(origin:.zero,size:screen.frame.size))
                view.theme = theme
                view.animationSpeed = animationSpeed
                view.extraMetricsEnabled = extraMetricsEnabled
                view.thermalEnabled = thermalEnabled
                view.weatherText = weather.summary
                view.autoresizingMask = [.width,.height]
                window.contentView = view
                view.startAnimations()
                desktopWindows[id] = window
                NotificationCenter.default.addObserver(self, selector:#selector(updateAnimationState), name:NSWindow.didChangeOcclusionStateNotification, object:window)
                views.append(view)
                view.refreshTelemetry()
            }
            guard let window = desktopWindows[id] else { continue }
            activeDisplayIDs.insert(id)
            window.setFrame(screen.frame, display:true)
            window.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopWindow)) + 1)
            window.orderFront(nil)
            configureHeader(on:screen, id:id)
        }
        if !showPreviewManually {
            previewWindow?.orderOut(nil)
            (previewWindow?.contentView as? NoirView)?.setAnimationPaused(true)
        }
        updateAnimationState()
    }

    @objc private func screensChanged(_ notification: Notification) {
        // Let AppKit finish its display transition before moving an existing window.
        DispatchQueue.main.asyncAfter(deadline:.now()+0.7) { [weak self] in self?.configureDisplays() }
    }

    @objc private func openPreview() {
        showPreviewManually = true
        makePreview()
        previewWindow?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps:true)
        updateAnimationState()
    }

    @objc private func applyDesktop() {
        showPreviewManually = false
        closePreviewWindow()
        configureDisplays()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        weather.onChange = { [weak self] text in
            self?.views.forEach { $0.weatherText = text }
        }
        weather.enabled = UserDefaults.standard.object(forKey:settingsPrefix+"Weather") as? Bool ?? true
        weather.fahrenheit = UserDefaults.standard.bool(forKey:settingsPrefix+"Fahrenheit")
        weather.refreshMinutes = max(5, min(120, UserDefaults.standard.integer(forKey:settingsPrefix+"Minutes") == 0 ? 30 : UserDefaults.standard.integer(forKey:settingsPrefix+"Minutes")))
        configureDisplays()
        weather.refresh()
        let item = NSStatusBar.system.statusItem(withLength:NSStatusItem.variableLength)
        item.button?.title = "◈"
        item.button?.toolTip = "NOIR OS Live"
        let menu = NSMenu()
        let previewItem = NSMenuItem(title:"Show Movable Preview", action:#selector(openPreview), keyEquivalent:"")
        previewItem.target = self; menu.addItem(previewItem)
        let desktopItem = NSMenuItem(title:"Use Desktop Background", action:#selector(applyDesktop), keyEquivalent:"")
        desktopItem.target = self; menu.addItem(desktopItem)
        let displays = NSMenu(title:"Display Selection")
        displayMenu = displays
        menu.delegate = self
        let displayItem = NSMenuItem(title:"Display Selection", action:nil, keyEquivalent:"")
        displayItem.submenu = displays
        menu.addItem(displayItem)
        updateDisplayMenu()
        let settingsItem = NSMenuItem(title:"Settings…", action:#selector(openSettings), keyEquivalent:"")
        settingsItem.target = self; menu.addItem(settingsItem)
        let pauseItem = NSMenuItem(title:"Pause Animation", action:#selector(togglePause(_:)), keyEquivalent:"")
        pauseItem.target = self; menu.addItem(pauseItem)
        let shortcutsItem = NSMenuItem(title:"Show Desktop Shortcuts", action:#selector(toggleShortcuts(_:)), keyEquivalent:"")
        shortcutsItem.target = self; shortcutsItem.state = shortcutsEnabled ? .on : .off
        shortcutsMenuItem = shortcutsItem; menu.addItem(shortcutsItem)
        let thermalItem = NSMenuItem(title:"Show Chip Temperature", action:#selector(toggleThermal(_:)), keyEquivalent:"")
        thermalItem.target = self; thermalItem.state = thermalEnabled ? .on : .off; menu.addItem(thermalItem)
        let weatherItem = NSMenuItem(title:"Refresh Weather", action:#selector(refreshWeather), keyEquivalent:"")
        weatherItem.target = self; menu.addItem(weatherItem)
        menu.addItem(NSMenuItem.separator())
        for (title, action) in [
            ("Open Finder", #selector(openFinderMenu)),
            ("Open Terminal", #selector(openTerminalMenu)),
            ("Open Activity Monitor", #selector(openActivityMenu))
        ] {
            let shortcut = NSMenuItem(title:title, action:action, keyEquivalent:"")
            shortcut.target = self; menu.addItem(shortcut)
        }
        menu.addItem(NSMenuItem.separator())
        let quitItem = NSMenuItem(title:"Quit NOIR OS Live", action:#selector(quit), keyEquivalent:"")
        quitItem.target = self; menu.addItem(quitItem)
        item.menu = menu; status = item
        for v in views where v.window?.isVisible == true { v.refreshTelemetry() }
        metrics = Timer.scheduledTimer(withTimeInterval:2, repeats:true) { [weak self] _ in
            guard let self else { return }
            let detected = Set(self.targetScreens().compactMap { self.displayID($0) })
            if detected != self.activeDisplayIDs {
                self.configureDisplays()
            }
            self.updateAnimationState()
            for view in self.views {
                guard let window = view.window, window.isVisible else { continue }
                if !self.pausedByBackground || window.occlusionState.contains(.visible) {
                    view.refreshTelemetry()
                }
            }
        }
        weatherTimer = Timer.scheduledTimer(withTimeInterval:60, repeats:true) { [weak self] _ in self?.weather.refresh() }
        NSWorkspace.shared.notificationCenter.addObserver(self, selector:#selector(updateAnimationState), name:NSWorkspace.activeSpaceDidChangeNotification, object:nil)
        NSWorkspace.shared.notificationCenter.addObserver(self, selector:#selector(updateAnimationState), name:NSWorkspace.didActivateApplicationNotification, object:nil)
        NotificationCenter.default.addObserver(self, selector:#selector(screensChanged(_:)), name:NSApplication.didChangeScreenParametersNotification, object:NSApp)
    }
    @objc private func openSettings() {
        if let window = settingsWindow { window.makeKeyAndOrderFront(nil); NSApp.activate(ignoringOtherApps:true); return }
        let window = NSWindow(contentRect:NSRect(x:0,y:0,width:430,height:500), styleMask:[.titled,.closable], backing:.buffered, defer:false)
        window.title = "NOIR OS Live — Settings"
        window.center()
        window.isReleasedWhenClosed = false
        window.delegate = self
        let content = NSView(frame:window.contentView!.bounds)
        window.contentView = content
        func label(_ title: String, _ y: CGFloat) {
            let field = NSTextField(labelWithString:title)
            field.frame = NSRect(x:24,y:y,width:175,height:25)
            content.addSubview(field)
        }
        label("Weather", 434)
        let weatherToggle = NSButton(checkboxWithTitle:"Enabled", target:self, action:#selector(changeWeather(_:)))
        weatherToggle.frame = NSRect(x:205,y:431,width:190,height:28)
        weatherToggle.state = weather.enabled ? .on : .off
        content.addSubview(weatherToggle)
        label("Temperature unit", 390)
        let unit = NSPopUpButton(frame:NSRect(x:205,y:386,width:185,height:30), pullsDown:false)
        unit.addItems(withTitles:["Celsius (°C)","Fahrenheit (°F)"])
        unit.selectItem(at:weather.fahrenheit ? 1 : 0)
        unit.target = self; unit.action = #selector(changeUnit(_:)); content.addSubview(unit)
        label("Weather refresh", 346)
        let interval = NSPopUpButton(frame:NSRect(x:205,y:342,width:185,height:30), pullsDown:false)
        for minutes in [5,15,30,60,120] { interval.addItem(withTitle:"\(minutes) minutes"); interval.lastItem?.representedObject = minutes }
        interval.selectItem(withTitle:"\(weather.refreshMinutes) minutes")
        interval.target = self; interval.action = #selector(changeInterval(_:)); content.addSubview(interval)
        label("Display", 302)
        let display = NSPopUpButton(frame:NSRect(x:205,y:298,width:185,height:30), pullsDown:false)
        for (title,value) in [("Automatic","automatic"),("Main","main"),("All external","allExternal"),("All displays","all")] {
            display.addItem(withTitle:title); display.lastItem?.representedObject = value
        }
        for screen in NSScreen.screens {
            display.addItem(withTitle:screen.localizedName)
            display.lastItem?.representedObject = "screen:" + screen.localizedName
        }
        if let index = display.itemArray.firstIndex(where: { ($0.representedObject as? String) == displaySelection }) { display.selectItem(at:index) }
        display.target = self; display.action = #selector(changeSettingsDisplay(_:)); content.addSubview(display)
        label("Theme", 258)
        let themeList = NSPopUpButton(frame:NSRect(x:205,y:254,width:185,height:30), pullsDown:false)
        themeList.addItems(withTitles:NOIRTheme.allCases.map(\.rawValue))
        themeList.selectItem(withTitle:theme.rawValue)
        themeList.target = self; themeList.action = #selector(changeTheme(_:)); content.addSubview(themeList)
        label("Desktop shortcuts", 214)
        let shortcutsToggle = NSButton(checkboxWithTitle:"Show", target:self, action:#selector(changeShortcuts(_:)))
        shortcutsToggle.frame = NSRect(x:205,y:211,width:185,height:28)
        shortcutsToggle.state = shortcutsEnabled ? .on : .off
        settingsShortcutsToggle = shortcutsToggle
        content.addSubview(shortcutsToggle)
        label("Animation speed", 170)
        let speedList = NSPopUpButton(frame:NSRect(x:205,y:166,width:185,height:30), pullsDown:false)
        speedList.addItems(withTitles:NOIRAnimationSpeed.allCases.map(\.rawValue))
        speedList.selectItem(withTitle:animationSpeed.rawValue)
        speedList.target = self; speedList.action = #selector(changeAnimationSpeed(_:)); content.addSubview(speedList)
        label("Pause on battery", 126)
        let batteryToggle = NSButton(checkboxWithTitle:"Enabled", target:self, action:#selector(changePauseOnBattery(_:)))
        batteryToggle.frame = NSRect(x:205,y:123,width:185,height:28)
        batteryToggle.state = pauseOnBattery ? .on : .off
        content.addSubview(batteryToggle)
        label("Extra metrics", 82)
        let extraToggle = NSButton(checkboxWithTitle:"Show disk, battery, uptime", target:self, action:#selector(changeExtraMetrics(_:)))
        extraToggle.frame = NSRect(x:205,y:79,width:210,height:28)
        extraToggle.state = extraMetricsEnabled ? .on : .off
        content.addSubview(extraToggle)
        let note = NSTextField(labelWithString:"Weather sends rounded coordinates and your IP address to Open-Meteo.")
        note.frame = NSRect(x:24,y:20,width:390,height:24)
        note.font = .systemFont(ofSize:10)
        content.addSubview(note)
        settingsWindow = window
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps:true)
    }
    func windowWillClose(_ notification: Notification) {
        guard let window = notification.object as? NSWindow else { return }
        if window === settingsWindow { settingsWindow = nil; settingsShortcutsToggle = nil }
        if window === previewWindow {
            NotificationCenter.default.removeObserver(self, name:NSWindow.didChangeOcclusionStateNotification, object:window)
            if let view = window.contentView as? NoirView {
                view.layer?.removeAllAnimations()
                views.removeAll { $0 === view }
            }
            previewWindow = nil
            showPreviewManually = false
            configureDisplays()
        }
    }
    func applicationWillTerminate(_ notification: Notification) {
        metrics?.invalidate()
        weatherTimer?.invalidate()
        NotificationCenter.default.removeObserver(self)
        NSWorkspace.shared.notificationCenter.removeObserver(self)
    }
    @objc private func changeTheme(_ sender: NSPopUpButton) {
        guard let selected = NOIRTheme(rawValue:sender.titleOfSelectedItem ?? "") else { return }
        theme = selected
    }
    @objc private func changeShortcuts(_ sender: NSButton) {
        shortcutsEnabled = sender.state == .on
        shortcutsMenuItem?.state = shortcutsEnabled ? .on : .off
        if shortcutsEnabled { configureDisplays() }
    }
    @objc private func changeAnimationSpeed(_ sender: NSPopUpButton) {
        guard let selected = NOIRAnimationSpeed(rawValue:sender.titleOfSelectedItem ?? "") else { return }
        animationSpeed = selected
    }
    @objc private func changePauseOnBattery(_ sender: NSButton) { pauseOnBattery = sender.state == .on }
    @objc private func changeExtraMetrics(_ sender: NSButton) { extraMetricsEnabled = sender.state == .on }
    @objc private func changeWeather(_ sender: NSButton) {
        let enabled = sender.state == .on
        UserDefaults.standard.set(enabled, forKey:settingsPrefix+"Weather")
        weather.enabled = enabled
    }
    @objc private func changeUnit(_ sender: NSPopUpButton) {
        weather.fahrenheit = sender.indexOfSelectedItem == 1
        UserDefaults.standard.set(weather.fahrenheit, forKey:settingsPrefix+"Fahrenheit")
    }
    @objc private func changeInterval(_ sender: NSPopUpButton) {
        guard let minutes = sender.selectedItem?.representedObject as? Int else { return }
        weather.refreshMinutes = minutes
        UserDefaults.standard.set(minutes, forKey:settingsPrefix+"Minutes")
    }
    @objc private func changeSettingsDisplay(_ sender: NSPopUpButton) {
        guard let value = sender.selectedItem?.representedObject as? String else { return }
        displaySelection = value
        configureDisplays()
    }
    @objc private func togglePause(_ sender: NSMenuItem) {
        pausedByUser.toggle(); sender.title = pausedByUser ? "Resume Animation" : "Pause Animation"
        updateAnimationState()
    }
    @objc private func toggleShortcuts(_ sender: NSMenuItem) {
        shortcutsEnabled.toggle()
        sender.state = shortcutsEnabled ? .on : .off
        settingsShortcutsToggle?.state = shortcutsEnabled ? .on : .off
        if shortcutsEnabled { configureDisplays() }
    }
    @objc private func toggleThermal(_ sender: NSMenuItem) {
        thermalEnabled.toggle()
        sender.state = thermalEnabled ? .on : .off
        for view in views {
            view.thermalEnabled = thermalEnabled
            if !thermalEnabled { view.telemetry.chipTemperature = .nan }
            view.needsDisplay = true
        }
    }
    @objc private func quit() { NSApp.terminate(nil) }
    @objc private func refreshWeather() { weather.refresh(force:true) }
    @objc private func updateAnimationState() {
        let foreground = NSWorkspace.shared.frontmostApplication?.bundleIdentifier
        pausedByBackground = foreground != nil && foreground != Bundle.main.bundleIdentifier && foreground != "com.apple.finder"
        if Date().timeIntervalSince(lastBatteryCheck) >= 15 {
            pausedByBattery = pauseOnBattery && Telemetry.isOnBattery()
            lastBatteryCheck = Date()
        }
        for window in headerWindows.values {
            if pausedByBackground || !shortcutsEnabled {
                if window.isVisible { window.orderOut(nil) }
            } else if !window.isVisible {
                window.orderFront(nil)
            }
        }
        for view in views {
            let window = view.window
            view.setAnimationPaused(pausedByUser || pausedByBattery || window?.isVisible != true || window?.occlusionState.contains(.visible) != true)
        }
    }
}
