import AppKit

// Only the current user's two system wallpaper processes are requested to
// restart. macOS relaunches them and reads the new catalogue and selection.
private func reloadWallpaper() throws {
  let targets = [
    "/System/Library/ExtensionKit/Extensions/WallpaperAerialsExtension.appex/Contents/MacOS/WallpaperAerialsExtension",
    "/System/Library/CoreServices/WallpaperAgent.app/Contents/MacOS/WallpaperAgent",
  ]
  let proc = Process()
  let pipe = Pipe()
  proc.executableURL = URL(fileURLWithPath: "/bin/ps")
  proc.arguments = ["-Ao", "uid=,pid=,comm="]
  proc.standardOutput = pipe
  try proc.run()
  let output = pipe.fileHandleForReading.readDataToEndOfFile()
  proc.waitUntilExit()
  guard proc.terminationStatus == 0 else { throw AerialFailure.refresh }
  let rows = String(decoding: output, as: UTF8.self).split(separator: "\n")
  for wanted in targets {
    for row in rows {
      let fields = row.split(maxSplits: 2, whereSeparator: { $0.isWhitespace })
      guard fields.count == 3, UInt32(fields[0]) == getuid(), let pid = Int32(fields[1]), pid > 1,
        fields[2].trimmingCharacters(in: .whitespaces) == wanted
      else { continue }
      if kill(pid, SIGTERM) != 0 && errno != ESRCH { throw AerialFailure.refresh }
    }
  }
}

// Stay in the calling task so cancellation reaches catalogue writes. Once the
// index has committed, always finish its refresh, even if the selection changed.
private func installAerial(
  _ store: AerialStore, asset: AerialAsset, files: URL, title: String, retry: Bool
) async throws {
  if try store.apply(asset, files: files, label: title) || retry {
    do { try reloadWallpaper() } catch { throw AerialFailure.refresh }
  }
}

@MainActor
final class AerialSync {
  private let cache = AerialCache(root: support.appendingPathComponent("Aerials"))
  private let store = AerialStore.system(backups: support.appendingPathComponent("Aerial Backups"))
  private let changed: () -> Void
  private var task: Task<Void, Never>?
  private var activation: Task<Void, Never>?
  private var applying = false
  private var pendingID: String?
  private var currentID: String?
  private var desired: Media?
  private var queue = [Media]()
  private var suspended = false
  private var activeID: String?
  private var ready = [String: AerialAsset]()
  private var errors = [String: String]()
  private var progress = 0
  private var reloadPending = false
  private(set) var enabled = AerialCache.supported && UserDefaults.standard.bool(forKey: "aerial")
  private(set) var syncError = false

  init(_ changed: @escaping () -> Void) {
    self.changed = changed
    cache.sweep()
  }
  func setEnabled(_ value: Bool) {
    guard AerialCache.supported else { return }
    enabled = value
    UserDefaults.standard.set(value, forKey: "aerial")
    if !value {
      task?.cancel()
      activation?.cancel()
      pendingID = nil
      activeID = nil
      syncError = false
      errors.removeAll()
    }
  }
  func remove(_ id: String) {
    if currentID == id { task?.cancel() }
    ready.removeValue(forKey: id)
    errors.removeValue(forKey: id)
    try? FileManager.default.removeItem(at: cache.folder(id))
  }
  func retry(_ id: String) {
    errors.removeValue(forKey: id)
    if desired?.id == id {
      syncError = false
      activeID = nil
    }
    advance()
  }
  func state(_ id: String) -> String {
    if let error = errors[id] { return error }
    if desired?.id == id && syncError { return "aerialError" }
    if activeID == id { return "lockActive" }
    if ready[id] != nil { return "lockReady" }
    if currentID == id && !suspended { return String(progress) + "%" }
    return "waiting"
  }

  func update(_ items: [Media], index: Int, suspended: Bool) {
    guard enabled else { return }
    self.suspended = suspended
    queue = items
    if items.indices.contains(index) { queue.insert(queue.remove(at: index), at: 0) }
    if desired?.id != queue.first?.id { syncError = false }
    desired = queue.first
    if pendingID != desired?.id || suspended {
      activation?.cancel()
      pendingID = nil
    }
    if suspended {
      task?.cancel()
      return
    }
    for item in items where ready[item.id] == nil && currentID != item.id {
      if let info = cache.lookup(item.id) { ready[item.id] = info }
    }
    advance()
  }

  private func advance() {
    guard enabled, !suspended else { return }
    if let target = desired, let info = ready[target.id], target.id != activeID,
      pendingID == nil, !applying, !syncError
    {
      pendingID = target.id
      // Skip intermediate selections while browsing quickly.
      activation = Task { [weak self] in
        do { try await Task.sleep(nanoseconds: 900_000_000) } catch { return }
        guard let self, !Task.isCancelled, self.enabled, !self.suspended,
          self.desired?.id == target.id
        else { return }
        self.applying = true
        do {
          try await installAerial(
            self.store, asset: info, files: self.cache.folder(target.id), title: target.title,
            retry: self.reloadPending)
          self.activeID = self.enabled ? target.id : nil
          self.reloadPending = false
        } catch is CancellationError {
          // A new selection, suspension, or opt-out superseded this update.
        } catch {
          if case AerialFailure.refresh = error { self.reloadPending = true }
          self.syncError = self.enabled && self.desired?.id == target.id
        }
        self.pendingID = nil
        self.applying = false
        self.changed()
        self.advance()
      }
    }
    guard #available(macOS 26, *), task == nil,
      let item = queue.first(where: { ready[$0.id] == nil && errors[$0.id] == nil })
    else { return }
    currentID = item.id
    progress = 0
    let cache = self.cache
    task = Task(priority: .utility) { [weak self] in
      guard let self else { return }
      do {
        let info = try await cache.prepare(id: item.id, source: item.video) { [weak self] value in
          Task { @MainActor [weak self] in
            guard let self, self.currentID == item.id else { return }
            let percent = Int(value * 100)
            if percent / 5 != self.progress / 5 {
              self.progress = percent
              self.changed()
            }
          }
        }
        if self.queue.contains(where: { $0.id == item.id }) {
          self.ready[item.id] = info
        } else {
          try? FileManager.default.removeItem(at: cache.folder(item.id))
        }
      } catch {
        if !Task.isCancelled {
          if case AerialFailure.disk = error {
            self.errors[item.id] = "noSpace"
          } else {
            self.errors[item.id] = "encodeError"
          }
        }
      }
      self.currentID = nil
      self.task = nil
      self.advance()
      self.changed()
    }
  }
}
