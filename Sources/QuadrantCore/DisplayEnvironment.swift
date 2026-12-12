import AppKit

public struct DisplayInfo: Equatable, Identifiable, Sendable {
    /// Stable per physical display (the CoreGraphics display UUID).
    public var id: String
    public var name: String
    public var spec: ScreenSpec
    public var isBuiltin: Bool

    public init(id: String, name: String, spec: ScreenSpec, isBuiltin: Bool) {
        self.id = id
        self.name = name
        self.spec = spec
        self.isBuiltin = isBuiltin
    }
}

/// Everything the coordinator needs from the system, so tests can stand in for it.
@MainActor
public protocol DisplayEnvironment: AnyObject {
    func displays() -> [DisplayInfo]
    func currentWallpaper(for id: String) -> URL?
    func setWallpaper(_ url: URL, for id: String) throws
}

@MainActor
public final class SystemDisplayEnvironment: DisplayEnvironment {
    public init() {}

    public func displays() -> [DisplayInfo] {
        NSScreen.screens.compactMap { screen in
            guard let number = Self.displayID(of: screen), let id = Self.uuid(of: number) else { return nil }
            let scale = screen.backingScaleFactor
            let frame = screen.frame, visible = screen.visibleFrame
            let insets = PixelInsets(
                top: max(screen.safeAreaInsets.top, frame.maxY - visible.maxY) * scale,
                left: max(0, visible.minX - frame.minX) * scale,
                bottom: max(0, visible.minY - frame.minY) * scale,
                right: max(0, frame.maxX - visible.maxX) * scale)
            let spec = ScreenSpec(pixelSize: CGSize(width: frame.width * scale, height: frame.height * scale),
                                  scale: scale, insets: insets)
            return DisplayInfo(id: id, name: screen.localizedName, spec: spec, isBuiltin: CGDisplayIsBuiltin(number) != 0)
        }
    }

    public func currentWallpaper(for id: String) -> URL? {
        screen(for: id).flatMap { NSWorkspace.shared.desktopImageURL(for: $0) }
    }

    public func setWallpaper(_ url: URL, for id: String) throws {
        guard let screen = screen(for: id) else { throw CocoaError(.fileNoSuchFile) }
        let background = Palette.background
        try NSWorkspace.shared.setDesktopImageURL(url, for: screen, options: [
            .imageScaling: NSImageScaling.scaleProportionallyUpOrDown.rawValue,
            .allowClipping: true,
            .fillColor: NSColor(srgbRed: background.r, green: background.g, blue: background.b, alpha: 1),
        ])
    }

    /// The display that carries the menu bar.
    public var mainDisplayID: String? {
        NSScreen.screens.first.flatMap(Self.displayID(of:)).flatMap(Self.uuid(of:))
    }

    public func screen(for id: String) -> NSScreen? {
        NSScreen.screens.first { Self.displayID(of: $0).flatMap(Self.uuid(of:)) == id }
    }

    private static func displayID(of screen: NSScreen) -> CGDirectDisplayID? {
        (screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber)?.uint32Value
    }

    private static func uuid(of display: CGDirectDisplayID) -> String? {
        guard let uuid = CGDisplayCreateUUIDFromDisplayID(display)?.takeRetainedValue() else { return nil }
        return CFUUIDCreateString(nil, uuid) as String?
    }
}
