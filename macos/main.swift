import AVFoundation
import AppKit
import ServiceManagement
import UniformTypeIdentifiers
import WebKit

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

final class Clip {
  let index: Int
  let player = AVQueuePlayer()
  let loop: AVPlayerLooper
  let layer: AVPlayerLayer
  var ready: NSKeyValueObservation?

  init(_ index: Int, url: URL) {
    self.index = index
    player.isMuted = true
    player.volume = 0
    player.allowsExternalPlayback = false
    player.audiovisualBackgroundPlaybackPolicy = .continuesIfPossible
    player.preventsDisplaySleepDuringVideoPlayback = false
    loop = AVPlayerLooper(player: player, templateItem: AVPlayerItem(url: url))
    layer = AVPlayerLayer(player: player)
    layer.videoGravity = .resizeAspectFill
    layer.autoresizingMask = [.layerWidthSizable, .layerHeightSizable]
    layer.opacity = 0
  }

  func remove() {
    ready = nil
    player.pause()
    loop.disableLooping()
    layer.player = nil
    layer.removeFromSuperlayer()
    player.removeAllItems()
  }
}

final class Wallpaper: NSObject, NSApplicationDelegate, NSMenuDelegate, NSWindowDelegate,
  WKScriptMessageHandler, WKNavigationDelegate
{
  private let prefs = UserDefaults.standard
  private let login = SMAppService.mainApp
  private let desktop = DesktopWindow()
  private let tray = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
  private let menu = NSMenu()
  private var current: Clip?
  private var loading: Clip?
  private var timer: Timer?
  private var delay: DispatchWorkItem?
  private var asleep = false
  private var inactive = false
  private var locked = false
  private var covered = false
  private var paused = false
  private var media = [Media]()
  private var libraryReadOnly = false
  private var interval: TimeInterval = 300
  private var rotating: Bool { interval > 0 }
  private var still = false
  private lazy var aerial = AerialSync { [weak self] in self?.publish() }
  private func syncLock() {
    aerial.update(
      media, index: index,
      suspended: locked || asleep || inactive || blocked == "saving" || blocked == "appPause")
  }
  private func setAerial(_ enabled: Bool) {
    guard AerialCache.supported, let panel else { return }
    if !enabled {
      aerial.setEnabled(false)
      publish()
      return
    }
    let alert = NSAlert()
    alert.messageText = translated("syncLock")
    alert.informativeText = translated("syncWarning")
    alert.addButton(withTitle: translated("cancel"))
    alert.addButton(withTitle: translated("syncLock"))
    alert.beginSheetModal(for: panel) { [weak self] response in
      guard let self else { return }
      if response == .alertSecondButtonReturn {
        self.still = false
        self.prefs.set(false, forKey: "matchBackground")
        self.aerial.setEnabled(true)
        self.syncLock()
      }
      self.publish()
    }
  }
  private var panel: NSWindow?
  private var web: WKWebView?
  private var busy = false
  private let periods = [0, 60, 300, 600, 900, 1800, 3600]
  private var index = 0
  private var visibleDisplay = false
  private var failure: String?
  private var powerStatusNow = powerStatus()
  private var powerPoll: Timer?
  private var frontApp = NSWorkspace.shared.frontmostApplication?.bundleIdentifier
  private var appRules: [String: String] {
    prefs.dictionary(forKey: "apps") as? [String: String] ?? [:]
  }
  private var blocked: String {
    if powerStatusNow.suspends(mode: prefs.integer(forKey: "energy")) { return "saving" }
    if let frontApp, appRules[frontApp] != nil { return "appPause" }
    if !visibleDisplay || asleep || inactive || locked || (covered && prefs.bool(forKey: "hide")) {
      return "covered"
    }
    return ""
  }
  private var shouldPlay: Bool { !paused && blocked.isEmpty }
  private var lastBlock = ""
  private var lastDisplay: String?
  private func applyGravity() {
    let fit = prefs.bool(forKey: "fit")
    desktop.backgroundColor = fit ? .black : .clear
    for c in [current, loading].compactMap({ $0 }) {
      c.layer.videoGravity = fit ? .resizeAspect : .resizeAspectFill
    }
  }
  @objc private func appChanged(_ note: Notification) {
    frontApp = NSWorkspace.shared.frontmostApplication?.bundleIdentifier
    if !appRules.isEmpty { applyPlayback() }
  }
  private func refreshPower() {
    powerStatusNow = powerStatus()
    if blocked != lastBlock { applyPlayback() }
  }
  private func chooseRule() {
    guard let panel else { return }
    let picker = NSOpenPanel()
    picker.allowedContentTypes = [.applicationBundle]
    picker.canChooseDirectories = false
    picker.directoryURL = URL(fileURLWithPath: "/Applications")
    picker.beginSheetModal(for: panel) { [weak self] answer in
      guard let self, answer == .OK, let url = picker.url,
        let id = Bundle(url: url)?.bundleIdentifier,
        id != Bundle.main.bundleIdentifier
      else { return }
      var rules = self.appRules
      rules[id] = url.deletingPathExtension().lastPathComponent
      self.prefs.set(rules, forKey: "apps")
      self.applyPlayback()
      self.publish()
    }
  }

  func applicationDidFinishLaunching(_ notification: Notification) {
    prefs.register(defaults: [
      "period": prefs.bool(forKey: "keepSingleVideo") ? 0 : 300, "matchBackground": false,
      "energy": 1, "hide": true, "language": "system", "display": "auto",
    ])
    do {
      let library = try readLibrary(
        selectedID: prefs.string(forKey: "clipID"), legacyIndex: prefs.integer(forKey: "clipIndex"))
      media = library.items
      if let restored = library.index {
        index = restored
      } else if !media.isEmpty {
        // An unrelated fallback clip must not become the system wallpaper.
        if aerial.enabled { aerial.setEnabled(false) }
        prefs.set(false, forKey: "matchBackground")
      }
    } catch {
      libraryReadOnly = true
      failure = "save"
    }
    let seconds = prefs.integer(forKey: "period")
    if periods.contains(seconds) { interval = Double(seconds) }
    still = !aerial.enabled && prefs.bool(forKey: "matchBackground")
    powerPoll = Timer.scheduledTimer(withTimeInterval: 12, repeats: true) { [weak self] _ in
      self?.refreshPower()
    }
    powerPoll?.tolerance = 2
    menu.delegate = self
    menu.autoenablesItems = false
    tray.menu = menu
    updateIcon()
    let nc = NotificationCenter.default
    nc.addObserver(
      self, selector: #selector(layout), name: NSApplication.didChangeScreenParametersNotification,
      object: nil)
    nc.addObserver(
      self, selector: #selector(checkVisibility),
      name: NSWindow.didChangeOcclusionStateNotification, object: desktop)
    let ws = NSWorkspace.shared.notificationCenter
    for name in [
      NSWorkspace.screensDidSleepNotification, NSWorkspace.screensDidWakeNotification,
      NSWorkspace.sessionDidResignActiveNotification,
      NSWorkspace.sessionDidBecomeActiveNotification,
      NSWorkspace.willSleepNotification, NSWorkspace.didWakeNotification,
    ] {
      ws.addObserver(self, selector: #selector(power(_:)), name: name, object: nil)
    }
    ws.addObserver(
      self, selector: #selector(appChanged(_:)),
      name: NSWorkspace.didActivateApplicationNotification, object: nil)
    ws.addObserver(
      self, selector: #selector(spaceChanged), name: NSWorkspace.activeSpaceDidChangeNotification,
      object: nil)
    // The system draws its own wallpaper while the session is locked.
    for name in ["com.apple.screenIsLocked", "com.apple.screenIsUnlocked"] {
      DistributedNotificationCenter.default().addObserver(
        self, selector: #selector(lockChanged(_:)), name: Notification.Name(name), object: nil,
        suspensionBehavior: .deliverImmediately)
    }
    layout()
    if !media.isEmpty { select(index) }
    if !CommandLine.arguments.contains("--background")
      && (media.isEmpty || CommandLine.arguments.contains("--show") || login.status != .enabled)
    {
      showPanel()
    }
  }

  func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool
  {
    showPanel()
    return false
  }

  @objc private func spaceChanged() {
    checkVisibility()
    if still && media.indices.contains(index) { setBackdrop() }
  }

  private func changeBackdrop(_ enabled: Bool) {
    still = enabled
    prefs.set(enabled, forKey: "matchBackground")
    failure = nil
    setBackdrop()
    publish()
  }

  private func setBackdrop(force: Bool = false) {
    do {
      if still && media.indices.contains(index) {
        try applyStill(media[index], force: force)
      } else {
        try restoreStill()
      }
    } catch { failure = "background" }
  }

  @objc private func layout() {
    let screen = selectedDisplay()
    let moved = screen?.screenID != lastDisplay
    lastDisplay = screen?.screenID
    visibleDisplay = screen != nil
    if let screen {
      desktop.setFrame(screen.frame, display: true)
      if !media.isEmpty { desktop.orderFrontRegardless() }
      checkVisibility()
      if moved && current != nil && still { setBackdrop() }
    } else {
      desktop.orderOut(nil)
    }
    applyPlayback()
    publish()
  }

  @objc private func lockChanged(_ note: Notification) {
    locked = note.name.rawValue == "com.apple.screenIsLocked"
    if !locked { refreshPower() }
    applyPlayback()
    scheduleNext()
  }

  @objc private func power(_ note: Notification) {
    switch note.name {
    case NSWorkspace.screensDidSleepNotification, NSWorkspace.willSleepNotification: asleep = true
    case NSWorkspace.screensDidWakeNotification, NSWorkspace.didWakeNotification: asleep = false
    case NSWorkspace.sessionDidResignActiveNotification: inactive = true
    case NSWorkspace.sessionDidBecomeActiveNotification: inactive = false
    default: break
    }
    if !asleep && !inactive {
      refreshPower()
      layout()
    }
    applyPlayback()
    scheduleNext()
  }

  @objc private func checkVisibility() {
    delay?.cancel()
    if desktop.occlusionState.contains(.visible) {
      covered = false
      applyPlayback()
    } else {
      let action = DispatchWorkItem { [weak self] in
        guard let self, !self.desktop.occlusionState.contains(.visible) else { return }
        guard !self.covered else { return }
        self.covered = true
        self.applyPlayback()
        // Prepare a frame close to the static background while the desktop is fully covered.
        if self.still && !self.paused && !self.locked && !self.asleep && !self.inactive
          && self.blocked == "covered" && self.prefs.bool(forKey: "hide")
        {
          self.current?.player.seek(
            to: CMTime(seconds: 0.25, preferredTimescale: 600), toleranceBefore: .zero,
            toleranceAfter: .zero)
        }
      }
      delay = action
      DispatchQueue.main.asyncAfter(deadline: .now() + 2, execute: action)
    }
  }

  private func applyPlayback() {
    syncLock()
    let reason = blocked
    if lastBlock != reason {
      let before = lastBlock
      lastBlock = reason
      if (before != "covered" && !before.isEmpty) || (reason != "covered" && !reason.isEmpty) {
        scheduleNext()
      }
      publish()
    }
    for clip in [current, loading].compactMap({ $0 }) {
      if shouldPlay { clip.player.play() } else { clip.player.pause() }
    }
  }

  private func scheduleNext() {
    timer?.invalidate()
    timer = nil
    guard
      media.count > 1 && rotating && !paused && !asleep && !inactive && !locked
        && (blocked.isEmpty || blocked == "covered")
    else { return }
    let next = Timer(timeInterval: interval, repeats: false) { [weak self] _ in
      self?.nextVideo()
    }
    timer = next
    RunLoop.main.add(next, forMode: .common)
  }

  private func select(_ number: Int) {
    guard media.indices.contains(number) else { return }
    defer { publish() }
    let url = media[number].video
    guard fm.fileExists(atPath: url.path), let root = desktop.contentView?.layer else {
      failure = "fail"
      return
    }
    index = number
    if !desktop.isVisible && visibleDisplay { desktop.orderFrontRegardless() }
    scheduleNext()
    loading?.remove()
    loading = nil
    failure = nil
    // A quick A → B → A selection may reuse A's visible layer. Persist
    // A before returning so the backdrop and next launch match the panel.
    prefs.set(media[index].id, forKey: "clipID")
    prefs.set(index, forKey: "clipIndex")
    if still { setBackdrop() }
    if current?.index == number {
      applyPlayback()
      return
    }
    let next = Clip(number, url: url)
    loading = next
    applyGravity()
    CATransaction.begin()
    CATransaction.setDisableActions(true)
    next.layer.frame = root.bounds
    root.addSublayer(next.layer)
    CATransaction.commit()
    next.ready = next.layer.observe(\.isReadyForDisplay, options: [.new, .initial]) {
      [weak self, weak next] layer, _ in
      guard layer.isReadyForDisplay else { return }
      DispatchQueue.main.async {
        guard let self, let next, next === self.loading else { return }
        self.reveal(next)
      }
    }
    applyPlayback()
  }

  private func reveal(_ next: Clip) {
    next.ready = nil
    let old = current
    current = next
    loading = nil
    CATransaction.begin()
    CATransaction.setDisableActions(true)
    CATransaction.setCompletionBlock { old?.remove() }
    next.layer.opacity = 1
    if old != nil {
      let fade = CABasicAnimation(keyPath: "opacity")
      fade.fromValue = 0
      fade.toValue = 1
      fade.duration = 0.5
      fade.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
      next.layer.add(fade, forKey: "reveal")
    }
    CATransaction.commit()
    applyPlayback()
  }

  private func updateIcon() {
    tray.button?.image = NSImage(
      systemSymbolName: paused ? "pause.rectangle.fill" : "play.rectangle.fill",
      accessibilityDescription: translated("title"))
    tray.button?.toolTip = translated("title")
  }

  @discardableResult private func item(
    _ name: String, _ action: Selector? = nil, checked: Bool = false
  ) -> NSMenuItem {
    let entry = NSMenuItem(title: name, action: action, keyEquivalent: "")
    entry.target = self
    entry.isEnabled = action != nil
    entry.state = checked ? .on : .off
    menu.addItem(entry)
    return entry
  }

  func menuNeedsUpdate(_ menu: NSMenu) {
    menu.removeAllItems()
    item(translated("open") + "…", #selector(showPanel))
    if !media.isEmpty {
      item(translated(paused ? "play" : "pause"), #selector(togglePause))
      if media.count > 1 { item(translated("next"), #selector(nextVideo)) }
      menu.addItem(.separator())
      let text = translated("rotation")
      item(text, #selector(toggleRotation), checked: rotating)
      for (n, clip) in media.enumerated() {
        item(clip.title, #selector(choose(_:)), checked: n == index).tag = n
      }
      menu.addItem(.separator())
    }
    item(
      translated("login") + (login.status == .requiresApproval ? "…" : ""), #selector(toggleLogin),
      checked: login.status == .enabled)
    item(translated("quit"), #selector(turnOff))
  }

  @objc private func togglePause() {
    paused.toggle()
    updateIcon()
    applyPlayback()
    scheduleNext()
    publish()
  }
  @objc private func nextVideo() { step(1) }
  private func step(_ n: Int) {
    guard !media.isEmpty else { return }
    paused = false
    updateIcon()
    select(nextIndex(index, media.count, n, shuffle: prefs.bool(forKey: "shuffle")))
  }
  @objc private func choose(_ sender: NSMenuItem) {
    paused = false
    updateIcon()
    select(sender.tag)
  }
  @objc private func toggleRotation() { setInterval(rotating ? 0 : 300) }
  private func setInterval(_ value: Int) {
    guard periods.contains(value) else { return }
    interval = Double(value)
    prefs.set(value, forKey: "period")
    scheduleNext()
    publish()
  }
  @objc private func toggleLogin() {
    defer { publish() }
    do {
      switch login.status {
      case .enabled: try login.unregister()
      case .requiresApproval: SMAppService.openSystemSettingsLoginItems()
      default: try login.register()
      }
    } catch { SMAppService.openSystemSettingsLoginItems() }
  }
  @objc private func turnOff() {
    do { try restoreStill() } catch {
      failure = "save"
      publish()
      return
    }

    if login.status == .enabled || login.status == .requiresApproval {
      do { try login.unregister() } catch { SMAppService.openSystemSettingsLoginItems() }
    }
    NSApp.terminate(nil)
  }

  @objc private func showPanel() {
    if panel == nil {
      do {
        let page = mediaDir.appendingPathComponent("panel.html")
        try fm.createDirectory(at: mediaDir, withIntermediateDirectories: true)
        guard let source = Bundle.main.url(forResource: "index", withExtension: "html") else {
          throw CocoaError(.fileNoSuchFile)
        }
        try Data(contentsOf: source).write(to: page, options: .atomic)
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .nonPersistent()
        config.mediaTypesRequiringUserActionForPlayback = []
        config.userContentController.add(self, name: "host")
        let view = WKWebView(
          frame: NSRect(x: 0, y: 0, width: 870, height: 546), configuration: config)
        view.navigationDelegate = self
        view.underPageBackgroundColor = NSColor(calibratedWhite: 0.08, alpha: 1)
        let w = NSWindow(
          contentRect: view.frame, styleMask: [.titled, .closable, .miniaturizable, .resizable],
          backing: .buffered, defer: false)
        w.title = "Video Wallpaper"
        w.appearance = NSAppearance(named: .darkAqua)
        w.titlebarAppearsTransparent = true
        w.backgroundColor = NSColor(srgbRed: 21 / 255, green: 21 / 255, blue: 25 / 255, alpha: 1)
        w.isReleasedWhenClosed = false
        w.contentMinSize = NSSize(width: 728, height: 500)
        w.contentMaxSize = NSSize(width: 1160, height: 760)
        w.collectionBehavior = [.moveToActiveSpace, .fullScreenAuxiliary]
        w.delegate = self
        w.contentView = view
        w.center()
        panel = w
        web = view
        view.loadFileURL(page, allowingReadAccessTo: mediaDir)
      } catch {
        NSAlert(error: error).runModal()
        return
      }
    }
    NSApp.activate(ignoringOtherApps: true)
    panel?.makeKeyAndOrderFront(nil)
    publish()
  }

  func webView(
    _ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
    decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
  ) {
    let allowed =
      action.request.url?.standardizedFileURL
      == mediaDir.appendingPathComponent("panel.html").standardizedFileURL
    decisionHandler(allowed && action.targetFrame?.isMainFrame == true ? .allow : .cancel)
  }
  func windowWillClose(_ notification: Notification) {
    web?.configuration.userContentController.removeScriptMessageHandler(forName: "host")
    web?.stopLoading()
    web = nil
    panel = nil
  }
  private func publish() {
    guard let web else { return }
    let entries = media.map { item in
      var entry = [
        "id": item.id, "title": item.title, "src": item.video.absoluteString,
        "poster": item.still.absoluteString,
      ]
      if aerial.enabled { entry["lock"] = aerial.state(item.id) }
      return entry
    }
    let state: [String: Any] = [
      "system": "macOS", "items": entries, "index": index, "paused": paused,
      "seconds": Int(interval),
      "error": failure ?? "", "busy": busy, "still": still, "login": login.status == .enabled,
    ]
    var payload = state
    if AerialCache.supported { payload["aerial"] = aerial.enabled }
    payload["displays"] = NSScreen.screens.map { ["id": $0.screenID, "name": $0.localizedName] }
    payload["display"] = prefs.string(forKey: "display")
    payload["apps"] = appRules.map { ["id": $0.key, "name": $0.value] }.sorted {
      ($0["name"] ?? "") < ($1["name"] ?? "")
    }
    payload["blocked"] = blocked
    payload["energy"] = prefs.integer(forKey: "energy")
    payload["language"] = prefs.string(forKey: "language")
    for key in ["fit", "shuffle", "hide"] { payload[key] = prefs.bool(forKey: key) }
    web.callAsyncJavaScript(
      "if(window.wallpaperState) window.wallpaperState(state)",
      arguments: ["state": payload], in: nil, in: .page, completionHandler: nil)
  }

  func userContentController(
    _ controller: WKUserContentController, didReceive message: WKScriptMessage
  ) {
    guard message.frameInfo.isMainFrame, message.webView === web,
      let text = message.body as? String,
      let dict = try? JSONSerialization.jsonObject(with: Data(text.utf8)) as? [String: Any],
      let kind = dict["type"] as? String, let n = dict["value"] as? Int
    else { return }
    let id = dict["id"] as? String
    switch kind {
    case "ready": publish()
    case "import": addVideos()
    case "language":
      if let id, id == "system" || catalog[id] != nil {
        prefs.set(id, forKey: "language")
        updateIcon()
        publish()
      }
    case "energy":
      if (0...2).contains(n) {
        prefs.set(n, forKey: "energy")
        refreshPower()
        publish()
      }
    case "display":
      guard let id, id == "auto" || NSScreen.screens.contains(where: { $0.screenID == id }) else {
        return
      }
      do { if still { try restoreStill() } } catch {
        failure = "background"
        publish()
        return
      }
      prefs.set(id, forKey: "display")
      layout()
      if still && !media.isEmpty { setBackdrop() }
      publish()
    case "fit", "shuffle", "hide":
      prefs.set(n == 1, forKey: kind)
      if kind == "fit" {
        applyGravity()
        if still && !media.isEmpty { setBackdrop(force: true) }
      }
      applyPlayback()
      publish()
    case "addApp": chooseRule()
    case "removeApp":
      if let id {
        var rules = appRules
        rules.removeValue(forKey: id)
        prefs.set(rules, forKey: "apps")
        applyPlayback()
        publish()
      }
    case "next": step(1)
    case "previous": step(-1)
    case "pause": togglePause()
    case "select":
      if media.indices.contains(n) && media[n].id == id {
        paused = false
        updateIcon()
        select(n)
      }
    case "remove":
      if let found = media.firstIndex(where: { $0.id == id }) { remove(found) }
    case "interval": setInterval(n)
    case "login": if (login.status == .enabled) != (n == 1) { toggleLogin() }
    case "aerial": setAerial(n == 1)
    case "retry":
      if let id, media.contains(where: { $0.id == id }) {
        aerial.retry(id)
        publish()
      }
    case "still":
      guard !aerial.enabled else { return }
      if n == 1 && !still, let panel {
        let alert = NSAlert()
        alert.messageText = translated("still")
        alert.informativeText = translated("stillWarning")
        alert.addButton(withTitle: translated("cancel"))
        alert.addButton(withTitle: translated("still"))
        alert.beginSheetModal(for: panel) { [weak self] response in
          if response == .alertSecondButtonReturn {
            self?.changeBackdrop(true)
          } else {
            self?.publish()
          }
        }
      } else if n == 0 {
        changeBackdrop(false)
      }
    case "quit": turnOff()
    default: break
    }
  }
  private func addVideos() {
    guard let panel, !busy else { return }
    guard !libraryReadOnly else {
      failure = "save"
      publish()
      return
    }
    let picker = NSOpenPanel()
    picker.allowedContentTypes = [.mpeg4Movie, .quickTimeMovie, UTType(filenameExtension: "m4v")!]
    picker.allowsMultipleSelection = true
    picker.canChooseDirectories = false
    picker.beginSheetModal(for: panel) { [weak self] answer in
      guard let self, answer == .OK else { return }
      let urls = picker.urls
      self.busy = true
      self.failure = nil
      self.publish()
      DispatchQueue.global(qos: .userInitiated).async {
        let added = urls.compactMap { try? Media.copy(from: $0) }
        DispatchQueue.main.async {
          self.busy = false
          let first = self.media.count
          do {
            try saveLibrary(self.media + added)
            self.media.append(contentsOf: added)
            if !added.isEmpty {
              self.paused = false
              self.updateIcon()
              self.select(first)
            }
            if added.count != urls.count { self.failure = "fail" }
          } catch {
            // Nothing was committed. Only remove this batch's private copies.
            for item in added {
              try? fm.removeItem(at: item.video)
              try? fm.removeItem(at: item.still)
            }
            self.failure = "save"
          }
          self.publish()
        }
      }
    }
  }

  private func remove(_ n: Int) {
    var remaining = media
    let old = remaining.remove(at: n)
    do { try saveLibrary(remaining) } catch {
      failure = "save"
      publish()
      return
    }
    timer?.invalidate()
    loading?.remove()
    loading = nil
    current?.remove()
    current = nil
    media = remaining
    aerial.remove(old.id)
    if media.isEmpty {
      desktop.orderOut(nil)
      index = 0
      prefs.removeObject(forKey: "clipID")
      prefs.removeObject(forKey: "clipIndex")
      syncLock()
      paused = false
      updateIcon()
      setBackdrop()
    } else {
      select((n < index ? index - 1 : index) % media.count)
    }
    try? fm.removeItem(at: old.video)
    if selectedDisplay().flatMap({ NSWorkspace.shared.desktopImageURL(for: $0) }) != old.still {
      try? fm.removeItem(at: old.still)
    }
    publish()
  }
}
let application = NSApplication.shared
application.setActivationPolicy(.accessory)
let delegate = Wallpaper()
application.delegate = delegate
application.run()
