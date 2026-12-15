import Foundation

@main struct StoreTests {
  static func main() async throws {
    let fm = FileManager.default
    let root = fm.temporaryDirectory.resolvingSymlinksInPath().appendingPathComponent(
      UUID().uuidString)
    defer { try? fm.removeItem(at: root) }
    let store = AerialStore(
      root: root, bundled: root.appendingPathComponent("bundled.json"),
      backups: root.appendingPathComponent("history"))
    try fm.createDirectory(
      at: root.appendingPathComponent("Store"), withIntermediateDirectories: true)
    let manifest = root.appendingPathComponent("aerials/manifest/entries.json")
    let index = root.appendingPathComponent("Store/Index.plist")
    let apple: [String: Any] = ["id": "sample", "protected": "keep"]
    let bytes = try JSONSerialization.data(
      withJSONObject: [
        "assets": [apple], "categories": [apple], "version": 2, "initialAssetCount": 1,
      ] as [String: Any])
    try bytes.write(to: store.bundled)
    let old = ["Type": "individual", "custom": "keep"]
    let tree: [String: Any] = [
      "AllSpacesAndDisplays": old, "SystemDefault": old, "Displays": ["screen": old],
      "Spaces": ["one": ["Default": old, "Displays": ["screen": old]] as [String: Any]],
    ]
    let original = try PropertyListSerialization.data(
      fromPropertyList: tree, format: .binary, options: 0)
    try original.write(to: index)
    for filename in ["native.mov", "native.png"] {
      try Data([1, 2, 3]).write(to: root.appendingPathComponent(filename))
    }
    let a = AerialAsset(id: UUID(), width: 1920, height: 1080)
    let b = AerialAsset(id: UUID(), width: 1920, height: 1080)
    for asset in [a, b, a] {
      let changed = try store.apply(asset, files: root, label: "Test")
      precondition(changed)
      let repeatChange = try store.apply(asset, files: root, label: "Test")
      precondition(!repeatChange)
      let snapshot = try Data(contentsOf: index)
      let next = try store.selection(snapshot, id: asset.id.uuidString)
      precondition(snapshot == next)
    }
    let oldManifest = try Data(contentsOf: manifest)
    let cat = try JSONSerialization.jsonObject(with: oldManifest) as! [String: Any]
    let assets = cat["assets"] as! [[String: Any]]
    precondition(assets.count == 3 && assets[0]["protected"] as? String == "keep")
    let backups = try fm.contentsOfDirectory(at: store.backups, includingPropertiesForKeys: nil)
    let originals = backups.compactMap {
      try? Data(contentsOf: $0.appendingPathComponent("Index.plist"))
    }
    precondition(originals.contains(original) && originals.count == 3)
    let beforeCancel = try Data(contentsOf: index)
    let cancelled = Task {
      withUnsafeCurrentTask { $0?.cancel() }
      return try store.apply(b, files: root, label: "Cancelled")
    }
    do {
      _ = try await cancelled.value
      fatalError("Cancelled selection was committed")
    } catch is CancellationError {}
    let afterCancel = try Data(contentsOf: index)
    precondition(beforeCancel == afterCancel)
    let invalid = Data("invalid".utf8)
    try invalid.write(to: index)
    do {
      _ = try store.apply(b, files: root, label: "Bad")
      fatalError("Unexpected write")
    } catch {}
    let untouched = try Data(contentsOf: manifest)
    precondition(untouched == oldManifest)
    print("Aerial store tests passed")
  }
}
