import XCTest
import SwiftUI
@testable import LifeWall

/// Renders every wallpaper mode (normal + Ronin) and Ronin animation frames to PNG.
/// Always checks that rendering works; writes files only when PREVIEW_DIR is set (CI).
@MainActor
final class RenderTests: XCTestCase {
    private var outputDir: URL? {
        ProcessInfo.processInfo.environment["PREVIEW_DIR"].map { URL(fileURLWithPath: $0) }
    }

    private func sampleSnapshot(_ mode: Mode, ronin: Bool) -> Snapshot {
        let now = Date()
        var s = Snapshot()
        s.now = now
        s.mode = mode
        s.ronin = ronin
        s.battery = mode == .lowBattery ? 14 : 82
        s.here = Pin(lat: 32.2432, lon: 77.1892, name: "Manali")
        s.altitude = 2050
        s.climbToday = 320
        s.pressureDrop = 3
        s.baseFloors = 2
        s.steps = 2140
        s.streak = 6
        s.reminders = ["Mock interview: system design", "Finish API tests", "Book train tickets"]
        s.focusToday = 3.4
        s.focusWeek = 14.2
        s.sunrise = now.addingTimeInterval(-3600)
        s.sunset = now.addingTimeInterval(3600)
        s.golden = now.addingTimeInterval(1800)
        s.cardQ = "N+1 queries"
        s.cardA = "1 parent + N child queries. Fix: JOIN FETCH or entity graph"
        return s
    }

    private var sampleState: AppState {
        var state = AppState()
        state.base = Pin(lat: 32.2510, lon: 77.1960, name: "Hotel Snow View")
        state.home = Pin(lat: 21.1458, lon: 79.0882, name: "Home", tz: "Asia/Kolkata")
        state.cities = ["\(Calendar.current.component(.year, from: .now))|Manali"]
        return state
    }

    func testRenderAllModes() throws {
        let modes: [Mode] = [.morning, .work, .study, .sleep, .travel, .lowBattery, .offline, .pack]
        for ronin in [false, true] {
            for mode in modes {
                let view = WallpaperView(s: sampleSnapshot(mode, ronin: ronin), cfg: Settings(), state: sampleState)
                let renderer = ImageRenderer(content: view)
                renderer.scale = 2
                let image = try XCTUnwrap(renderer.uiImage, "no image for \(mode)")
                XCTAssertEqual(image.size.width * image.scale, 750, accuracy: 1)
                XCTAssertEqual(image.size.height * image.scale, 1334, accuracy: 1)
                try save(image, name: "\(ronin ? "ronin" : "wall")-\(mode.rawValue)")
            }
        }
    }

    func testRenderRoninAnimationFrames() throws {
        let poses: [RoninPose] = [.stance, .train, .meditate, .walk]
        let frames: [Double] = [0, 0.3, 0.6, 0.9]
        let bg = Color(red: 0.03, green: 0.012, blue: 0.012)
        let strip = HStack(spacing: 0) {
            ForEach(poses, id: \.self) { pose in
                VStack(spacing: 0) {
                    ForEach(frames, id: \.self) { t in
                        Canvas { g, size in
                            RoninArt.draw(&g, size: size, pose: pose, t: t, speed: 1, animated: true,
                                          style: RoninStyle(background: bg))
                        }
                        .frame(width: 150, height: 210)
                    }
                }
            }
        }
        .background(bg)
        let renderer = ImageRenderer(content: strip)
        renderer.scale = 2
        let image = try XCTUnwrap(renderer.uiImage)
        XCTAssertGreaterThan(image.size.width, 0)
        try save(image, name: "ronin-frames")
    }

    func testRenderRoninDifferentAcrossTime() throws {
        func pixels(_ t: Double) throws -> Data {
            let view = Canvas { g, size in
                RoninArt.draw(&g, size: size, pose: .meditate, t: t, speed: 1, animated: true,
                              style: RoninStyle(background: .black))
            }
            .frame(width: 100, height: 140)
            let image = try XCTUnwrap(ImageRenderer(content: view).uiImage)
            return try XCTUnwrap(image.pngData())
        }
        XCTAssertNotEqual(try pixels(0), try pixels(0.4), "scarf should move over time")
    }

    private func save(_ image: UIImage, name: String) throws {
        guard let dir = outputDir else { return }
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        try XCTUnwrap(image.pngData()).write(to: dir.appendingPathComponent("\(name).png"))
    }
}
