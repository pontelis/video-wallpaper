import Foundation

// Private macOS formats. Only used after an explicit opt-in. The store never
// replaces an existing movie or removes an Apple catalogue entry.
struct AerialStore {
  typealias Row = [String: Any]
  let root: URL
  let bundled: URL
  let backups: URL
  private let manager = FileManager.default
  private let provider = "com.apple.wallpaper.choice.aerials"
  private var index: URL { root.appendingPathComponent("Store/Index.plist") }
  private var manifest: URL { root.appendingPathComponent("aerials/manifest/entries.json") }

  static func system(backups: URL) -> AerialStore {
    AerialStore(
      root: FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(
        "Library/Application Support/com.apple.wallpaper"),
      bundled: URL(
        fileURLWithPath:
          "/System/Library/ExtensionKit/Extensions/WallpaperAerialsExtension.appex/Contents/Resources/entries.json"
      ), backups: backups)
  }

  private func object(_ data: Data) throws -> Row {
    guard let value = try JSONSerialization.jsonObject(with: data) as? Row else {
      throw AerialFailure.invalid
    }
    return value
  }

  private func plist(_ data: Data) throws -> Row {
    guard let value = try PropertyListSerialization.propertyList(from: data, format: nil) as? Row
    else { throw AerialFailure.invalid }
    return value
  }
  private func binary(_ value: Row) throws -> Data {
    try PropertyListSerialization.data(fromPropertyList: value, format: .binary, options: 0)
  }

  // Preserve unknown keys and use the existing system layout for each Space.
  func selection(_ data: Data, id: String) throws -> Data {
    var tree = try plist(data)
    let stamp = Date()
    let config = try binary(["assetID": id])
    let options = try binary(["values": Row()])
    let content: Row = [
      "Choices": [["Provider": provider, "Configuration": config, "Files": []] as Row],
      "Shuffle": "$null", "EncodedOptionValues": options,
    ]
    var changed = false
    func update(_ source: Any?) throws -> Row {
      guard var item = source as? Row, let kind = item["Type"] as? String,
        ["linked", "individual", "idle", "desktop"].contains(kind)
      else { throw AerialFailure.invalid }
      if kind == "linked", let linked = item["Linked"] as? Row, let old = linked["Content"] as? Row,
        let choices = old["Choices"] as? [Row], choices.count == 1,
        choices[0]["Provider"] as? String == provider,
        let bytes = choices[0]["Configuration"] as? Data,
        try plist(bytes)["assetID"] as? String == id
      {
        return item
      }
      changed = true
      item["Type"] = "linked"
      item.removeValue(forKey: "Desktop")
      item.removeValue(forKey: "Idle")
      item["Linked"] = ["Content": content, "LastSet": stamp, "LastUse": stamp] as Row
      return item
    }
    func updateGroup(_ source: Row) throws -> Row {
      var group = source
      if group["Default"] != nil { group["Default"] = try update(group["Default"]) }
      if let raw = group["Displays"] {
        guard let displays = raw as? [String: Row] else { throw AerialFailure.invalid }
        group["Displays"] = try displays.mapValues { try update($0) }
      }
      return group
    }
    for key in ["AllSpacesAndDisplays", "SystemDefault"] { tree[key] = try update(tree[key]) }
    guard let spaces = tree["Spaces"] as? [String: Row] else { throw AerialFailure.invalid }
    tree["Spaces"] = try spaces.mapValues(updateGroup)
    tree = try updateGroup(tree)
    return changed ? try binary(tree) : data
  }

  private func catalogue(_ source: Data, asset: AerialAsset, movie: URL, image: URL, label: String)
    throws -> Data
  {
    var tree = try object(source)
    guard let version = tree["version"] as? Int, version == 2,
      var assets = tree["assets"] as? [Row], !assets.isEmpty,
      var groups = tree["categories"] as? [Row], !groups.isEmpty,
      let initial = tree["initialAssetCount"] as? Int, initial <= assets.count
    else { throw AerialFailure.invalid }
    let id = asset.id.uuidString
    let shot = "VW_" + String(id.prefix(8))
    let matches = assets.filter { $0["id"] as? String == id }
    if let old = matches.first {
      guard matches.count == 1, old["shotID"] as? String == shot,
        old["url-4K-SDR-240FPS"] as? String == movie.absoluteString,
        old["previewImage"] as? String == image.absoluteString
      else { throw AerialFailure.invalid }
      return source
    }
    let title = "Video Wallpaper"
    var group = UUID().uuidString
    var sub = UUID().uuidString
    if let existing = groups.first(where: { row in
      guard row["localizedNameKey"] as? String == title,
        let rep = row["representativeAssetID"] as? String
      else { return false }
      return assets.contains {
        $0["id"] as? String == rep && $0["shotID"] as? String == "VW_" + String(rep.prefix(8))
      }
    }) {
      guard let key = existing["id"] as? String, let subs = existing["subcategories"] as? [Row],
        let subkey = subs.first?["id"] as? String
      else { throw AerialFailure.invalid }
      group = key
      sub = subkey
    } else {
      func category(_ key: String) -> Row {
        [
          "id": key, "localizedNameKey": title, "localizedDescriptionKey": title,
          "previewImage": image.absoluteString,
          "preferredOrder": 0, "representativeAssetID": id,
        ]
      }
      var categoryRow = category(group)
      categoryRow["subcategories"] = [category(sub)]
      groups.append(categoryRow)
    }
    assets.append([
      "id": id, "shotID": shot, "accessibilityLabel": label, "localizedNameKey": label,
      "categories": [group], "subcategories": [sub], "pointsOfInterest": ["0": shot + "_0"],
      "includeInShuffle": false, "showInTopLevel": true, "preferredOrder": 0,
      "width": asset.width, "height": asset.height, "previewImage": image.absoluteString,
      "url-4K-SDR-240FPS": movie.absoluteString,
    ])
    tree["categories"] = groups
    tree["assets"] = assets
    tree["initialAssetCount"] = assets.count
    return try JSONSerialization.data(
      withJSONObject: tree, options: [.sortedKeys, .withoutEscapingSlashes])
  }

  private func snapshot(indexData: Data, manifestData: Data?) throws {
    let folder = backups.appendingPathComponent("sync-" + UUID().uuidString)
    try manager.createDirectory(
      at: folder, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
    try indexData.write(to: folder.appendingPathComponent("Index.plist"), options: .atomic)
    try (manifestData ?? Data()).write(
      to: folder.appendingPathComponent(
        manifestData == nil ? "no-previous-manifest" : "entries.json"), options: .atomic)
    // Keep the first snapshot and seven recent ones. Never prune manual backups.
    let folders = try manager.contentsOfDirectory(
      at: backups, includingPropertiesForKeys: [.creationDateKey]
    )
    .filter {
      $0.lastPathComponent.hasPrefix("sync-")
        && UUID(uuidString: String($0.lastPathComponent.dropFirst(5))) != nil
    }
    .sorted { $0.creation < $1.creation }
    if folders.count > 8 {
      for stale in folders.dropFirst().dropLast(7) where stale != folder {
        for name in ["Index.plist", "entries.json", "no-previous-manifest"] {
          try? manager.removeItem(at: stale.appendingPathComponent(name))
        }
        if (try? manager.contentsOfDirectory(atPath: stale.path).isEmpty) == true {
          try? manager.removeItem(at: stale)
        }
      }
    }
  }

  private func readIfPresent(_ url: URL) throws -> Data? {
    do { return try Data(contentsOf: url) } catch CocoaError.fileReadNoSuchFile { return nil }
  }

  func apply(_ asset: AerialAsset, files: URL, label: String) throws -> Bool {
    try Task.checkCancellation()
    let id = asset.id.uuidString
    let movie = root.appendingPathComponent("aerials/videos/" + id + ".mov")
    let image = root.appendingPathComponent("aerials/thumbnails/" + id + ".png")
    for url in [index, manifest, movie, image] {
      guard url.resolvingSymlinksInPath().path == url.path else { throw AerialFailure.invalid }
    }
    let oldIndex = try Data(contentsOf: index)
    let oldCatalogue = try readIfPresent(manifest)
    let source = try oldCatalogue ?? Data(contentsOf: bundled)
    let updated = try catalogue(source, asset: asset, movie: movie, image: image, label: label)
    let selected = try selection(oldIndex, id: id)
    let copies = [
      (files.appendingPathComponent("native.mov"), movie),
      (files.appendingPathComponent("native.png"), image),
    ]
    var missing = [(URL, URL)]()
    for (src, dst) in copies {
      let meta = try src.resourceValues(forKeys: [.isRegularFileKey, .fileSizeKey])
      guard meta.isRegularFile == true, (meta.fileSize ?? 0) > 0 else {
        throw AerialFailure.invalid
      }
      if manager.fileExists(atPath: dst.path) {
        guard updated == source,
          try dst.resourceValues(forKeys: [.fileSizeKey]).fileSize == meta.fileSize
        else { throw AerialFailure.invalid }
      } else {
        missing.append((src, dst))
      }
    }
    guard oldCatalogue != updated || selected != oldIndex || !missing.isEmpty else { return false }
    try snapshot(indexData: oldIndex, manifestData: oldCatalogue)
    try manager.createDirectory(
      at: manifest.deletingLastPathComponent(), withIntermediateDirectories: true)
    var installed = [URL]()
    var wroteManifest = false
    do {
      for (src, dst) in missing {
        try manager.createDirectory(
          at: dst.deletingLastPathComponent(), withIntermediateDirectories: true)
        try manager.copyItem(at: src, to: dst)
        installed.append(dst)
      }
      guard try readIfPresent(manifest) == oldCatalogue, try Data(contentsOf: index) == oldIndex
      else { throw AerialFailure.changed }
      try Task.checkCancellation()
      if oldCatalogue != updated {
        try updated.write(to: manifest, options: .atomic)
        wroteManifest = true
      }
      guard try Data(contentsOf: index) == oldIndex, try Data(contentsOf: manifest) == updated
      else { throw AerialFailure.changed }
      try Task.checkCancellation()
      if selected != oldIndex { try selected.write(to: index, options: .atomic) }
      return true
    } catch {
      if wroteManifest, (try? Data(contentsOf: manifest)) == updated {
        if let oldCatalogue {
          try oldCatalogue.write(to: manifest, options: .atomic)
        } else {
          try manager.removeItem(at: manifest)
        }
      }
      if try readIfPresent(manifest) == oldCatalogue {
        for url in installed { try? manager.removeItem(at: url) }
      }
      throw error
    }
  }
}

extension URL {
  fileprivate var creation: Date {
    (try? resourceValues(forKeys: [.creationDateKey]).creationDate) ?? .distantPast
  }
}
