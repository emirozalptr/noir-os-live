import AppKit

final class NoirView: NSView {
    var telemetry = Telemetry()
    var weatherText = "LOCATION PENDING" {
        didSet { needsDisplay = true }
    }
    var thermalEnabled = true
    var theme: NOIRTheme = .emerald { didSet { startAnimations(); needsDisplay = true } }
    var animationSpeed: NOIRAnimationSpeed = .normal { didSet { startAnimations() } }
    var extraMetricsEnabled = true { didSet { needsDisplay = true } }
    var phase = 0.0
    var reducedMotion = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
    private var emerald: NSColor { theme.palette.accent }
    private var muted: NSColor { theme.palette.muted }
    private var animationSize = NSSize.zero
    private var animationLayers: [CALayer] = []
    private var animationsPaused = false
    override var isOpaque: Bool { true }

    override func layout() {
        super.layout()
        if bounds.size != animationSize {
            startAnimations()
            needsDisplay = true
        }
    }

    func startAnimations() {
        wantsLayer = true
        guard let root = layer else { return }
        animationLayers.forEach { $0.removeFromSuperlayer() }
        animationLayers.removeAll()
        animationSize = bounds.size
        guard !reducedMotion, bounds.width > 0, bounds.height > 0 else { return }
        let w = bounds.width, h = bounds.height
        let center = CGPoint(x:w*0.51, y:h*0.51)
        let radius = min(w*0.24, h*0.34)
        let radar = CAShapeLayer()
        radar.frame = CGRect(x:center.x-radius, y:center.y-radius, width:radius*2, height:radius*2)
        let sweep = CGMutablePath()
        for i in 0..<14 {
            let a = -Double(i)*0.025
            sweep.move(to:CGPoint(x:radius,y:radius))
            sweep.addLine(to:CGPoint(x:radius+radius*CGFloat(cos(a)), y:radius+radius*CGFloat(sin(a))))
        }
        radar.path = sweep
        radar.strokeColor = emerald.withAlphaComponent(0.12).cgColor
        radar.lineWidth = 0.8
        radar.fillColor = nil
        let globeMask = CAShapeLayer()
        globeMask.path = CGPath(ellipseIn:radar.bounds.insetBy(dx:1,dy:1), transform:nil)
        radar.mask = globeMask
        let rotation = CABasicAnimation(keyPath:"transform.rotation.z")
        rotation.fromValue = 0; rotation.toValue = Double.pi*2
        rotation.duration = 22 * animationSpeed.durationMultiplier; rotation.repeatCount = .infinity
        radar.add(rotation, forKey:"sweep")
        root.addSublayer(radar)
        animationLayers.append(radar)

        for index in 0..<3 {
            let wave = CAShapeLayer()
            let waveWidth = max(1,w-84)
            wave.frame = CGRect(x:42,y:center.y-65+CGFloat(index-1)*24,width:waveWidth,height:130)
            func path(_ phase: Double) -> CGPath {
                let result = CGMutablePath()
                var x: CGFloat = 0
                while x <= waveWidth {
                    let envelope = pow(max(0, 1-abs(x-waveWidth/2)/(waveWidth/2)), 1.6)
                    let y = 65 + (sin(Double(x)*0.013 + Double(index)*1.9 + phase)*20
                        + sin(Double(x)*0.031 - phase*0.6)*4)*envelope
                    if x == 0 { result.move(to:CGPoint(x:x,y:y)) }
                    else { result.addLine(to:CGPoint(x:x,y:y)) }
                    x += 8
                }
                result.addLine(to:CGPoint(x:waveWidth,y:65))
                return result
            }
            wave.path = path(0)
            wave.strokeColor = emerald.withAlphaComponent(index == 1 ? 0.16 : 0.07).cgColor
            wave.fillColor = nil
            wave.lineWidth = index == 1 ? 1.2 : 0.7
            let motion = CAKeyframeAnimation(keyPath:"path")
            motion.values = [path(0),path(1.5),path(3.0),path(4.5),path(2*Double.pi)]
            motion.duration = (13 + Double(index)*2) * animationSpeed.durationMultiplier
            motion.repeatCount = .infinity
            wave.add(motion, forKey:"energy")
            root.addSublayer(wave)
            animationLayers.append(wave)
        }
        setAnimationPaused(animationsPaused)
    }

    func setAnimationPaused(_ paused: Bool) {
        animationsPaused = paused
        guard let root = layer else { return }
        if paused && root.speed != 0 {
            root.timeOffset = root.convertTime(CACurrentMediaTime(), from:nil)
            root.speed = 0
        } else if !paused && root.speed == 0 {
            let pausedTime = root.timeOffset
            root.speed = 1; root.timeOffset = 0; root.beginTime = 0
            root.beginTime = root.convertTime(CACurrentMediaTime(), from:nil) - pausedTime
        }
    }

    func refreshTelemetry() {
        telemetry.sample(thermalEnabled: thermalEnabled)
        let c = NSPoint(x:bounds.width*0.51, y:bounds.height*0.51)
        let radius = min(bounds.width*0.24,bounds.height*0.34)
        let panelX = 42 + max(8,(c.x-radius-42-230)/2)
        let panelY = max(130,c.y-90)
        let rate = String(format:"↓ %.2f  ↑ %.2f MB/s",telemetry.netDown,telemetry.netUp)
        let rateWidth = NSAttributedString(string:rate, attributes:[.font:NSFont.monospacedSystemFont(ofSize:12, weight:.medium)]).size().width
        setNeedsDisplay(NSRect(x:panelX-12,y:panelY-30,width:max(290,rateWidth+24),height:265))
        if extraMetricsEnabled {
            let rightX = bounds.width-42-min(235,bounds.width*0.22)
            setNeedsDisplay(NSRect(x:rightX-8,y:panelY+14,width:260,height:90))
        }
    }

    private func label(_ string: String, x: CGFloat, y: CGFloat, size: CGFloat, color: NSColor, weight: NSFont.Weight = .regular, tracking: CGFloat = 0) {
        let paragraph = NSMutableParagraphStyle()
        paragraph.alignment = .left
        let font = NSFont.monospacedSystemFont(ofSize: size, weight: weight)
        let attr = NSAttributedString(string: string, attributes: [.font: font, .foregroundColor: color, .paragraphStyle: paragraph, .kern: tracking])
        attr.draw(at: NSPoint(x: x, y: y))
    }
    private func line(_ a: NSPoint, _ b: NSPoint, color: NSColor, width: CGFloat = 1) {
        color.setStroke()
        let p = NSBezierPath(); p.lineWidth = width; p.move(to: a); p.line(to: b); p.stroke()
    }
    private func circle(_ c: NSPoint, _ r: CGFloat, color: NSColor, width: CGFloat = 1) {
        color.setStroke(); let p = NSBezierPath(ovalIn: NSRect(x: c.x-r, y: c.y-r, width: r*2, height: r*2)); p.lineWidth = width; p.stroke()
    }
    private func bar(_ x: CGFloat, _ y: CGFloat, width: CGFloat, fraction: Double) {
        theme.palette.bar.setFill()
        NSBezierPath(rect: NSRect(x: x, y: y, width: width, height: 3)).fill()
        emerald.withAlphaComponent(0.84).setFill()
        NSBezierPath(rect: NSRect(x: x, y: y, width: width * CGFloat(min(1, max(0, fraction))), height: 3)).fill()
    }
    override func draw(_ dirtyRect: NSRect) {
        let w = bounds.width, h = bounds.height
        NSColor(calibratedRed: 0.013, green: 0.027, blue: 0.025, alpha: 1).setFill(); bounds.fill()
        guard let ctx = NSGraphicsContext.current?.cgContext else { return }
        let safeTop: CGFloat = 62, safeBottom: CGFloat = 95
        let active = NSRect(x: 42, y: safeBottom, width: w-84, height: h-safeTop-safeBottom)

        // A restrained radial bloom and a fine coordinate grid.
        let colors = [theme.palette.bloom.cgColor,
                      NSColor(calibratedRed: 0.012, green: 0.035, blue: 0.03, alpha: 0).cgColor] as CFArray
        let gradient = CGGradient(colorsSpace: CGColorSpaceCreateDeviceRGB(), colors: colors, locations: [0, 1])!
        ctx.drawRadialGradient(gradient, startCenter: CGPoint(x: w*0.52, y: h*0.48), startRadius: 10,
                               endCenter: CGPoint(x: w*0.52, y: h*0.48), endRadius: min(w,h)*0.58, options: [])
        let gridColor = emerald.withAlphaComponent(0.045)
        for x in stride(from: CGFloat(0), through: w, by: 48) { line(NSPoint(x:x,y:active.minY), NSPoint(x:x,y:active.maxY), color:gridColor) }
        for y in stride(from: active.minY, through: active.maxY, by: 48) { line(NSPoint(x:active.minX,y:y), NSPoint(x:active.maxX,y:y), color:gridColor) }

        let c = NSPoint(x:w*0.51, y:h*0.51)
        let radius = min(w*0.24, h*0.34)
        // Wire globe: curved meridians, latitudes, and orbit rings.
        circle(c, radius, color:emerald.withAlphaComponent(0.27))
        circle(c, radius*1.16, color:emerald.withAlphaComponent(0.09))
        circle(c, radius*1.34, color:emerald.withAlphaComponent(0.055))
        for lat in [-0.68, -0.34, 0.0, 0.34, 0.68] {
            let yy = c.y + radius*lat
            let rx = radius * sqrt(1-lat*lat)
            let p = NSBezierPath(ovalIn:NSRect(x:c.x-rx, y:yy-rx*0.23, width:rx*2, height:rx*0.46))
            p.lineWidth = 0.7; emerald.withAlphaComponent(0.16).setStroke(); p.stroke()
        }
        for scale in [0.32, 0.68] {
            let p = NSBezierPath(ovalIn:NSRect(x:c.x-radius*scale, y:c.y-radius, width:radius*scale*2, height:radius*2))
            p.lineWidth = 0.7; emerald.withAlphaComponent(0.17).setStroke(); p.stroke()
        }
        for i in 0..<18 {
            let a = Double(i)*2.39996, rr = radius * CGFloat(0.13 + Double((i*37)%83)/100)
            let p = NSPoint(x:c.x+cos(a)*rr, y:c.y+sin(a)*rr*0.88)
            circle(p, i%5 == 0 ? 2 : 1, color:emerald.withAlphaComponent(i%5 == 0 ? 0.5 : 0.2))
        }

        let logo = "N O I R"
        let fontSize = min(49, max(32, w*0.034))
        let attrs: [NSAttributedString.Key:Any] = [.font:NSFont.systemFont(ofSize:fontSize, weight:.ultraLight), .foregroundColor:NSColor(calibratedWhite:0.91, alpha:1), .kern:CGFloat(10)]
        let text = NSAttributedString(string:logo, attributes:attrs)
        text.draw(at:NSPoint(x:c.x-text.size().width/2, y:c.y-16))
        let subtitle = "O S   /   L I V E"
        let sub = NSAttributedString(string:subtitle, attributes:[.font:NSFont.monospacedSystemFont(ofSize:10, weight:.medium), .foregroundColor:emerald.withAlphaComponent(0.7), .kern:CGFloat(3)])
        sub.draw(at:NSPoint(x:c.x-sub.size().width/2, y:c.y-38))

        // Top starts below menu bar and notch; bottom ends above the Dock.
        line(NSPoint(x:active.minX,y:active.maxY), NSPoint(x:active.maxX,y:active.maxY), color:emerald.withAlphaComponent(0.22))
        label("NOIR / SYSTEM TELEMETRY", x:active.minX, y:active.maxY-27, size:10, color:emerald.withAlphaComponent(0.75), weight:.medium, tracking:1.5)
        // A separate, small click target window sits over this right-hand header.
        let leftWidth = c.x-radius-active.minX
        let panelX = active.minX+max(8,(leftWidth-230)/2)
        let panelY = max(active.minY+35,c.y-90)
        let cpuY = panelY+138, ramY = panelY+69, netY = panelY
        let degrees = telemetry.chipTemperature.isFinite ? String(format:"  /  CHIP %.0f°C",telemetry.chipTemperature) : "  /  CHIP —°C"
        label("CPU", x:panelX, y:cpuY+24, size:10, color:muted, weight:.medium, tracking:2)
        label(String(format:"%.1f%%",telemetry.cpu)+degrees, x:panelX, y:cpuY+6, size:12, color:emerald, weight:.medium)
        bar(panelX,cpuY-6,width:min(188,w*0.17),fraction:telemetry.cpu/100)
        label("RAM", x:panelX, y:ramY+24, size:10, color:muted, weight:.medium, tracking:2)
        label(String(format:"%.1f GB / %.0f%%",telemetry.memoryUsed,telemetry.memory), x:panelX, y:ramY+6, size:12, color:emerald, weight:.medium)
        bar(panelX,ramY-6,width:min(188,w*0.17),fraction:telemetry.memory/100)
        label("NETWORK / \(telemetry.interface)", x:panelX, y:netY+24, size:10, color:muted, weight:.medium, tracking:1)
        label(String(format:"↓ %.2f  ↑ %.2f MB/s",telemetry.netDown,telemetry.netUp), x:panelX, y:netY+6, size:12, color:emerald)
        line(NSPoint(x:panelX,y:netY-6), NSPoint(x:panelX+min(188,w*0.17),y:netY-6), color:emerald.withAlphaComponent(0.23), width:2)
        let wx = active.maxX-min(235,w*0.22)
        label("WEATHER / LOCAL", x:wx, y:panelY+162, size:10, color:muted, weight:.medium, tracking:1)
        label(weatherText, x:wx, y:panelY+135, size:13, color:emerald)
        label("OPEN-METEO  /  APPROX. LOCATION", x:wx, y:panelY+111, size:8, color:muted.withAlphaComponent(0.55))
        if extraMetricsEnabled {
            let disk = telemetry.diskUsedPercent.isFinite
                ? String(format:"DISK  %.0f%% USED  /  %.0f GB FREE",telemetry.diskUsedPercent,telemetry.diskFreeGB)
                : "DISK  —"
            label(disk, x:wx, y:panelY+74, size:10, color:emerald, weight:.medium)
            if let percent = telemetry.batteryPercent {
                label("BATTERY  \(percent)%  /  \(telemetry.batteryCharging ? "CHARGING" : "BATTERY")", x:wx, y:panelY+51, size:10, color:emerald, weight:.medium)
            }
            label(Telemetry.uptimeText(telemetry.uptime), x:wx, y:panelY+28, size:10, color:muted, weight:.medium)
        }
        line(NSPoint(x:active.minX,y:active.minY), NSPoint(x:active.maxX,y:active.minY), color:emerald.withAlphaComponent(0.2))
        label("SYSTEM ONLINE", x:active.minX, y:active.minY+12, size:9, color:emerald.withAlphaComponent(0.6), tracking:2)
        let platform = NSAttributedString(string:"APPLE SILICON", attributes:[.font:NSFont.monospacedSystemFont(ofSize:9, weight:.regular)])
        label("APPLE SILICON", x:active.maxX-platform.size().width, y:active.minY+12, size:9, color:muted.withAlphaComponent(0.62))
    }
}

