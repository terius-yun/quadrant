import AppKit

/// Puts a window above the lock screen.
///
/// macOS has no public way to do this. The window server (the private SkyLight framework) keeps
/// windows in "spaces" with a level each; the lock screen sits at level 300, and a window moved
/// into a space at level 400 is drawn over it. Being private, these functions can disappear in
/// any macOS update, so they are looked up by name at run time: if one is missing there is no
/// `LockScreenSpace`, and the rest of the app goes on without the lock screen feature.
@MainActor
public final class LockScreenSpace {
    public static let requiredSymbols = [
        "SLSMainConnectionID", "SLSSpaceCreate", "SLSSpaceSetAbsoluteLevel", "SLSShowSpaces",
        "SLSSpaceAddWindowsAndRemoveFromSpaces",
    ]
    /// Above the lock screen (300).
    static let level: Int32 = 400

    private typealias MainConnection = @convention(c) () -> Int32
    private typealias SpaceCreate = @convention(c) (Int32, Int, Int) -> UInt64
    private typealias SetLevel = @convention(c) (Int32, UInt64, Int32) -> Int32
    private typealias ShowSpaces = @convention(c) (Int32, CFArray) -> Int32
    private typealias MoveWindows = @convention(c) (Int32, UInt64, CFArray, Int32) -> Int32

    private let mainConnection: MainConnection
    private let spaceCreate: SpaceCreate
    private let setLevel: SetLevel
    private let showSpaces: ShowSpaces
    private let moveWindows: MoveWindows
    /// Made the first time a window is adopted.
    private var space: (connection: Int32, id: UInt64)?

    /// `nil` when any of the functions cannot be found. `lookup` stands in for the system in tests.
    public init?(lookup: ((String) -> UnsafeMutableRawPointer?)? = nil) {
        let find = lookup ?? Self.systemLookup
        var found: [UnsafeMutableRawPointer] = []
        for name in Self.requiredSymbols {
            guard let pointer = find(name) else { return nil }
            found.append(pointer)
        }
        mainConnection = unsafeBitCast(found[0], to: MainConnection.self)
        spaceCreate = unsafeBitCast(found[1], to: SpaceCreate.self)
        setLevel = unsafeBitCast(found[2], to: SetLevel.self)
        showSpaces = unsafeBitCast(found[3], to: ShowSpaces.self)
        moveWindows = unsafeBitCast(found[4], to: MoveWindows.self)
    }

    /// Moves the window into the space above the lock screen. From then on it is drawn over
    /// everything, locked or not, so the caller decides when it is visible.
    ///
    /// What these calls return is ignored on purpose: on macOS 27 they return values that do not
    /// mean success or failure, and the window appears all the same.
    public func adopt(_ window: NSWindow) {
        let current: (connection: Int32, id: UInt64)
        if let space {
            current = space
        } else {
            let connection = mainConnection()
            let id = spaceCreate(connection, 1, 0)
            _ = setLevel(connection, id, Self.level)
            _ = showSpaces(connection, [NSNumber(value: id)] as CFArray)
            current = (connection, id)
            space = current
        }
        _ = moveWindows(current.connection, current.id, [NSNumber(value: window.windowNumber)] as CFArray, 7)
    }

    private static let library = dlopen("/System/Library/PrivateFrameworks/SkyLight.framework/Versions/A/SkyLight", RTLD_NOW)

    private static func systemLookup(_ name: String) -> UnsafeMutableRawPointer? {
        guard let library else { return nil }
        return dlsym(library, name)
    }
}
