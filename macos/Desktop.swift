import AVFoundation
import AppKit

final class DesktopWindow: NSPanel {
  override var canBecomeKey: Bool { false }
  override var canBecomeMain: Bool { false }
  override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect {
    frameRect
  }
  init() {
    super.init(
      contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered,
      defer: false)
    level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopWindow)) + 1)
    collectionBehavior = [
      .canJoinAllSpaces, .stationary, .ignoresCycle, .fullScreenAuxiliary, .canJoinAllApplications,
    ]
    ignoresMouseEvents = true
    isReleasedWhenClosed = false
    isMovable = false
    hasShadow = false
    hidesOnDeactivate = false
    isExcludedFromWindowsMenu = true
    animationBehavior = .none
    isRestorable = false
    backgroundColor = .clear
    isOpaque = false
    let view = NSView(frame: .zero)
    view.wantsLayer = true
    view.layerContentsRedrawPolicy = .onSetNeedsDisplay
    view.layer?.masksToBounds = true
    contentView = view
  }
}

private final class Clip {
  let index: Int
  let player = AVQueuePlayer()
  let loop: AVPlayerLooper
  private(set) var layers = [String: AVPlayerLayer]()
  private var observations = [NSKeyValueObservation]()

  init(_ index: Int, url: URL) {
    self.index = index
    player.isMuted = true
    player.volume = 0
    player.allowsExternalPlayback = false
    player.audiovisualBackgroundPlaybackPolicy = .continuesIfPossible
    player.preventsDisplaySleepDuringVideoPlayback = false
    loop = AVPlayerLooper(player: player, templateItem: AVPlayerItem(url: url))
  }

  // A single player supplies one synchronized layer per desktop.
  func attach(to windows: [String: DesktopWindow], fit: Bool, ready: (() -> Void)? = nil) {
    observations.removeAll()
    for id in layers.keys where windows[id] == nil {
      let old = layers.removeValue(forKey: id)
      old?.player = nil
      old?.removeFromSuperlayer()
    }
    for (id, window) in windows {
      guard let root = window.contentView?.layer else { continue }
      let layer = layers[id] ?? AVPlayerLayer(player: player)
      layer.videoGravity = fit ? .resizeAspect : .resizeAspectFill
      layer.autoresizingMask = [.layerWidthSizable, .layerHeightSizable]
      layer.frame = root.bounds
      if layers[id] == nil {
        layer.opacity = ready == nil ? 1 : 0
        root.addSublayer(layer)
        layers[id] = layer
      }
      if let ready {
        observations.append(
          layer.observe(\.isReadyForDisplay, options: [.initial, .new]) {
            layer, _ in
            if layer.isReadyForDisplay { DispatchQueue.main.async { ready() } }
          })
      }
    }
  }

  func reveal(fade: Bool) {
    observations.removeAll()
    for layer in layers.values {
      layer.opacity = 1
      if fade {
        let animation = CABasicAnimation(keyPath: "opacity")
        animation.fromValue = 0
        animation.toValue = 1
        animation.duration = 0.5
        animation.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        layer.add(animation, forKey: "reveal")
      }
    }
  }

  func remove() {
    observations.removeAll()
    player.pause()
    loop.disableLooping()
    for layer in layers.values {
      layer.player = nil
      layer.removeFromSuperlayer()
    }
    layers.removeAll()
    player.removeAllItems()
  }
}

struct DisplayTarget {
  let id: String
  let frame: NSRect
}

final class DesktopPlayback: NSObject {
  private(set) var windows = [String: DesktopWindow]()
  private var current: Clip?
  private var loading: Clip?
  private var delay: DispatchWorkItem?
  private(set) var covered = false
  var onCoverageChange: (() -> Void)?
  var fit = false {
    didSet { updateLayers() }
  }
  var hasTarget: Bool { !windows.isEmpty }
  var hasClip: Bool { current != nil || loading != nil }
  private var anyVisible: Bool {
    windows.values.contains { $0.occlusionState.contains(.visible) }
  }

  func layout(_ screens: [DisplayTarget], selection: String) {
    let targets = screens.filter { selection == "auto" || selection == $0.id }
    let center = NotificationCenter.default
    for id in windows.keys where !targets.contains(where: { $0.id == id }) {
      guard let window = windows.removeValue(forKey: id) else { continue }
      center.removeObserver(
        self, name: NSWindow.didChangeOcclusionStateNotification, object: window)
      window.orderOut(nil)
      window.close()
    }
    for target in targets {
      let window: DesktopWindow
      if let existing = windows[target.id] {
        window = existing
      } else {
        window = DesktopWindow()
        windows[target.id] = window
        center.addObserver(
          self, selector: #selector(checkVisibility),
          name: NSWindow.didChangeOcclusionStateNotification, object: window)
      }
      window.setFrame(target.frame, display: true)
    }
    updateLayers()
    checkVisibility()
  }

  private func updateLayers() {
    CATransaction.begin()
    CATransaction.setDisableActions(true)
    for window in windows.values {
      window.backgroundColor = fit ? .black : .clear
    }
    current?.attach(to: windows, fit: fit)
    loading?.attach(to: windows, fit: fit) { [weak self, weak loading] in
      guard let self, let loading, loading === self.loading else { return }
      self.reveal(loading)
    }
    CATransaction.commit()
    if hasClip {
      for window in windows.values where !window.isVisible { window.orderFrontRegardless() }
    }
  }

  @objc func checkVisibility() {
    if anyVisible || !hasTarget || !hasClip {
      delay?.cancel()
      delay = nil
      if covered {
        covered = false
        onCoverageChange?()
      }
    } else if !covered && delay == nil {
      // Ignore transient occlusion during Space switches and display changes.
      let action = DispatchWorkItem { [weak self] in
        guard let self else { return }
        self.delay = nil
        guard self.hasClip, self.hasTarget, !self.anyVisible else { return }
        self.covered = true
        self.onCoverageChange?()
      }
      delay = action
      DispatchQueue.main.asyncAfter(deadline: .now() + 2, execute: action)
    }
  }

  func setPlaying(_ playing: Bool) {
    for clip in [current, loading].compactMap({ $0 }) {
      if playing { clip.player.play() } else { clip.player.pause() }
    }
  }

  func alignWithStill() {
    current?.player.seek(
      to: CMTime(seconds: 0.25, preferredTimescale: 600),
      toleranceBefore: .zero, toleranceAfter: .zero)
  }

  func select(_ number: Int, url: URL) {
    loading?.remove()
    loading = nil
    guard current?.index != number else { return }
    loading = Clip(number, url: url)
    updateLayers()
    checkVisibility()
  }

  private func reveal(_ next: Clip) {
    // A covered output may not produce a frame until it is exposed.
    guard next.layers.values.contains(where: { $0.isReadyForDisplay }) else { return }
    let old = current
    current = next
    loading = nil
    CATransaction.begin()
    CATransaction.setDisableActions(true)
    CATransaction.setCompletionBlock { old?.remove() }
    next.reveal(fade: old != nil)
    CATransaction.commit()
  }

  func clear() {
    loading?.remove()
    current?.remove()
    loading = nil
    current = nil
    for window in windows.values { window.orderOut(nil) }
    checkVisibility()
  }
}
