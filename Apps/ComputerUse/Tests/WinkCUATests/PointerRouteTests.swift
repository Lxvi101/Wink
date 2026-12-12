import AppKit
import Testing
@testable import WinkCUA

struct PointerRouteTests {
    @Test
    func `requires current window and inside point`() throws {
        let frame = CGRect(x: -120, y: 20, width: 100, height: 50)
        let point = CGPoint(x: -80, y: 40)
        try PointerRoute.validate(point, in: frame, observed: frame)
        #expect(throws: ToolError.self) {
            try PointerRoute.validate(point, in: frame, observed: frame.offsetBy(dx: 1, dy: 0))
        }
        for outside in [CGPoint(x: -121, y: 40), CGPoint(x: -20, y: 40), CGPoint(x: -90, y: 70)] {
            #expect(throws: ToolError.self) {
                try PointerRoute.validate(outside, in: frame, observed: frame)
            }
        }
    }

    @Test
    func `selects transport by application`() {
        #expect(!PointerRoute.usesSkyLight(bundleID: "com.apple.TextEdit", info: [:]))
        #expect(PointerRoute.usesSkyLight(bundleID: "com.google.Chrome.beta", info: [:]))
        #expect(PointerRoute.usesSkyLight(bundleID: nil, info: ["NSPrincipalClass": "AtomApplication"]))
        #expect(PointerRoute.usesSkyLight(bundleID: nil, info: ["ElectronAsarIntegrity": [:]]))
        #expect(PointerRoute.usesSkyLight(bundleID: nil, info: ["UIDeviceFamily": [1]]))
    }

    @Test
    func `refuses missing window and wrong frontmost process`() {
        let target = InputTarget(pid: -1, windowID: nil, foreground: true)
        #expect(throws: ToolError.self) { try target.checkFocus() }
        #expect(throws: ToolError.self) { try PointerRoute(target, at: .zero) }
    }
}
