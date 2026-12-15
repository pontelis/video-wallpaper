import AVFoundation
import AppKit

// Run without arguments for the layout checks. With a local test MP4, also exercise
// AppKit occlusion notifications using two small, non-interactive test windows.
@main
@MainActor
struct DisplayTests {
  static func main() {
    let app = NSApplication.shared
    app.setActivationPolicy(.accessory)
    let desktop = DesktopPlayback()
    let laptop = DisplayTarget(id: "laptop", frame: CGRect(x: 0, y: 0, width: 1440, height: 900))
    let external = DisplayTarget(
      id: "external", frame: CGRect(x: -480, y: 900, width: 1920, height: 1080))
    let pair = [laptop, external]
    desktop.layout(pair, selection: "auto")
    precondition(desktop.windows.count == 2 && !desktop.hasClip)
    precondition(desktop.windows["external"]?.frame == external.frame)
    precondition(!desktop.windows.values.contains(where: { $0.isVisible }))
    let kept = desktop.windows["external"]
    desktop.layout(pair.reversed(), selection: "external")
    precondition(desktop.windows.count == 1 && desktop.windows["external"] === kept)
    desktop.layout([laptop], selection: "external")
    precondition(!desktop.hasTarget)
    desktop.layout(pair, selection: "external")
    precondition(desktop.windows.count == 1 && desktop.windows["external"] != nil)
    desktop.layout([laptop], selection: "auto")
    precondition(desktop.windows.count == 1 && desktop.windows["laptop"] != nil)
    desktop.layout([], selection: "auto")
    precondition(!desktop.hasTarget)
    print("Display layout checks passed")
    guard CommandLine.arguments.count == 2 else { return }
    let file = URL(fileURLWithPath: CommandLine.arguments[1])
    precondition(FileManager.default.fileExists(atPath: file.path))
    Task { @MainActor in
      await playback(desktop, file)
      exit(0)
    }
    app.run()
  }

  static func waitUntil(_ condition: () -> Bool) async {
    for _ in 0..<100 {
      if condition() { return }
      try? await Task.sleep(nanoseconds: 50_000_000)
    }
    fatalError("Timed out waiting for desktop playback")
  }

  static func layers(_ desktop: DesktopPlayback) -> [AVPlayerLayer] {
    desktop.windows.values.flatMap { window in
      window.contentView?.layer?.sublayers?.compactMap { $0 as? AVPlayerLayer } ?? []
    }
  }

  static func playback(_ desktop: DesktopPlayback, _ file: URL) async {
    let screens = NSScreen.screens
    let targets = (0...1).map { i in
      let frame = screens[i % screens.count].frame
      return DisplayTarget(
        id: String(i),
        frame: CGRect(
          x: frame.maxX - 90 * CGFloat(i + 1), y: frame.minY + 40, width: 64, height: 36))
    }
    let covers = targets.map { target in
      let cover = NSWindow(
        contentRect: target.frame.insetBy(dx: -3, dy: -3),
        styleMask: .borderless, backing: .buffered, defer: false)
      cover.level = NSWindow.Level(rawValue: NSWindow.Level.floating.rawValue + 1)
      cover.isOpaque = true
      cover.backgroundColor = .black
      cover.hasShadow = false
      cover.ignoresMouseEvents = true
      return cover
    }
    desktop.onCoverageChange = { [weak desktop] in
      guard let desktop else { return }
      desktop.setPlaying(desktop.hasTarget && !desktop.covered)
    }
    desktop.layout(targets, selection: "auto")
    for window in desktop.windows.values { window.level = .floating }
    desktop.select(0, url: file)
    desktop.setPlaying(true)
    await waitUntil {
      let videos = layers(desktop)
      return videos.count == 2 && videos.allSatisfy { $0.isReadyForDisplay && $0.opacity == 1 }
    }
    let player = layers(desktop)[0].player!
    precondition(layers(desktop).allSatisfy { $0.player === player })
    covers[0].orderFrontRegardless()
    try? await Task.sleep(nanoseconds: 2_300_000_000)
    precondition(!desktop.covered && player.rate == 1)
    covers[1].orderFrontRegardless()
    await waitUntil { desktop.covered && player.rate == 0 }
    covers[0].orderOut(nil)
    await waitUntil { !desktop.covered && player.rate == 1 }
    covers[1].orderOut(nil)
    desktop.select(1, url: file)
    desktop.select(0, url: file)
    desktop.layout([targets[0]], selection: "auto")
    precondition(layers(desktop).count == 1 && layers(desktop).first?.player === player)
    desktop.layout(targets, selection: "auto")
    desktop.fit = true
    await waitUntil {
      layers(desktop).count == 2
        && layers(desktop).allSatisfy {
          $0.player === player && $0.videoGravity == .resizeAspect && $0.isReadyForDisplay
        }
    }
    desktop.setPlaying(false)
    desktop.layout(targets, selection: "1")
    precondition(player.rate == 0 && layers(desktop).count == 1)
    desktop.clear()
    precondition(layers(desktop).isEmpty && !desktop.hasClip)
    print("Shared player, occlusion, switching and reconnect checks passed")
  }
}
