import AppKit

enum NOIRTheme: String, CaseIterable {
    case emerald = "Emerald", amber = "Amber", blue = "Blue", red = "Red"

    static func resolve(_ stored: String?) -> NOIRTheme { NOIRTheme(rawValue:stored ?? "") ?? .emerald }

    var palette: (accent:NSColor, muted:NSColor, bloom:NSColor, bar:NSColor) {
        switch self {
        case .emerald: return (.init(calibratedRed:0.14,green:0.79,blue:0.52,alpha:1), .init(calibratedRed:0.38,green:0.57,blue:0.51,alpha:1), .init(calibratedRed:0.025,green:0.16,blue:0.11,alpha:0.49), .init(calibratedRed:0.11,green:0.23,blue:0.19,alpha:1))
        case .amber: return (.init(calibratedRed:0.95,green:0.66,blue:0.22,alpha:1), .init(calibratedRed:0.64,green:0.54,blue:0.38,alpha:1), .init(calibratedRed:0.19,green:0.11,blue:0.025,alpha:0.49), .init(calibratedRed:0.26,green:0.20,blue:0.11,alpha:1))
        case .blue: return (.init(calibratedRed:0.27,green:0.68,blue:0.96,alpha:1), .init(calibratedRed:0.43,green:0.59,blue:0.70,alpha:1), .init(calibratedRed:0.025,green:0.10,blue:0.19,alpha:0.49), .init(calibratedRed:0.10,green:0.18,blue:0.27,alpha:1))
        case .red: return (.init(calibratedRed:0.93,green:0.32,blue:0.34,alpha:1), .init(calibratedRed:0.66,green:0.45,blue:0.46,alpha:1), .init(calibratedRed:0.19,green:0.035,blue:0.045,alpha:0.49), .init(calibratedRed:0.25,green:0.12,blue:0.14,alpha:1))
        }
    }
}

enum NOIRAnimationSpeed: String, CaseIterable {
    case slow = "Slow", normal = "Normal", fast = "Fast"
    static func resolve(_ stored: String?) -> NOIRAnimationSpeed { NOIRAnimationSpeed(rawValue:stored ?? "") ?? .normal }
    var durationMultiplier: Double {
        switch self { case .slow: return 1.5; case .normal: return 1; case .fast: return 0.65 }
    }
}
