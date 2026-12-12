import AppKit

/// Keep the same transport split as WindowRoutedApplicationClassifier in WinkAutomationKit.
/// This server ships independently of that package.
struct PointerRoute {
    typealias SetLocation = @convention(c) (CGEvent, CGFloat, CGFloat) -> Void
    typealias Send = @convention(c) (pid_t, CGEvent) -> Void
    private static let skyLight = dlopen(
        "/System/Library/PrivateFrameworks/SkyLight.framework/SkyLight", RTLD_LAZY | RTLD_GLOBAL)
    private static let setLocation: SetLocation? = {
        _ = PointerRoute.skyLight
        guard let symbol = dlsym(UnsafeMutableRawPointer(bitPattern: -2), "CGEventSetWindowLocation")
        else { return nil }
        return unsafeBitCast(symbol, to: SetLocation.self)
    }()

    private static let send: Send? = {
        guard let library = PointerRoute.skyLight, let symbol = dlsym(library, "SLEventPostToPid") else { return nil }
        return unsafeBitCast(symbol, to: Send.self)
    }()

    static func usesSkyLight(bundleID: String?, info: [String: Any]) -> Bool {
        let identifier = bundleID?.lowercased() ?? ""
        let chromium = [
            "com.google.chrome",
            "org.chromium.chromium",
            "com.microsoft.edgemac",
            "com.brave.browser",
            "com.vivaldi.vivaldi",
            "company.thebrowser.browser",
        ]
        return chromium.contains(where: identifier.hasPrefix)
            || (info["NSPrincipalClass"] as? String)?.lowercased().contains("atomapplication") == true
            || info["ElectronAsarIntegrity"] != nil || info["UIApplicationSceneManifest"] != nil
            || info["UIDeviceFamily"] != nil
    }

    let target: InputTarget
    let window: CGWindowID
    let frame: CGRect
    private var sender: Send?

    init(_ target: InputTarget, at point: CGPoint, moving: Bool = false) throws {
        guard let id = target.windowID else {
            throw ToolError("No target window. Open or select a window before sending pointer input.")
        }
        guard let rows = CGWindowListCopyWindowInfo(.optionIncludingWindow, id) as? [[String: Any]],
              let row = rows.first, row[kCGWindowOwnerPID as String] as? pid_t == target.pid,
              let bounds = row[kCGWindowBounds as String] as? [String: Any],
              let frame = CGRect(dictionaryRepresentation: bounds as CFDictionary),
              let app = NSRunningApplication(processIdentifier: target.pid),
              !app.isTerminated else { throw InputError.unavailableRoute }
        if !moving {
            try Self.validate(point, in: frame, observed: target.observedFrame)
        }
        self.target = target
        self.window = id
        self.frame = frame
        self.sender = nil
        if target.foreground {
            try target.checkFocus()
            return
        }
        guard Self.setLocation != nil else { throw InputError.unavailableRoute }
        let info = app.bundleURL.flatMap(Bundle.init(url:))?.infoDictionary ?? [:]
        if Self.usesSkyLight(bundleID: app.bundleIdentifier, info: info) {
            guard let send = Self.send else { throw InputError.unavailableRoute }
            self.sender = send
        }
    }

    static func validate(_ point: CGPoint, in frame: CGRect, observed: CGRect?) throws {
        guard observed == nil || observed == frame else {
            throw ToolError("Window moved or resized. Refresh get_app_state before clicking.")
        }
        guard frame.contains(point) else {
            throw ToolError(
                "Point outside the selected window. Select the intended window or use an accessibility action.")
        }
    }

    func post(_ event: CGEvent) {
        if self.target.foreground {
            event.post(tap: .cghidEventTap)
            return
        }
        // Fields 91/92 alone leave NSEvent.windowNumber at zero.
        event.setIntegerValueField(.eventTargetUnixProcessID, value: Int64(self.target.pid))
        event.setIntegerValueField(CGEventField(rawValue: 51)!, value: Int64(self.window))
        event.setIntegerValueField(.mouseEventWindowUnderMousePointer, value: Int64(self.window))
        event.setIntegerValueField(.mouseEventWindowUnderMousePointerThatCanHandleThisEvent, value: Int64(self.window))
        Self.setLocation?(event, event.location.x - self.frame.minX, event.location.y - self.frame.minY)
        if let sender = self.sender {
            sender(self.target.pid, event)
        } else {
            event.postToPid(self.target.pid)
        }
    }
}
