import Foundation

struct AerialAsset: Codable, Equatable {
  let id: UUID
  let width: Int
  let height: Int
}

enum AerialFailure: Error { case disk, invalid, changed, unsupported, refresh }

struct AerialCache {
  let root: URL

  static var supported: Bool {
    (26...27).contains(ProcessInfo.processInfo.operatingSystemVersion.majorVersion)
  }

  func folder(_ id: String) -> URL {
    precondition(UUID(uuidString: id) != nil)
    return root.appendingPathComponent(id, isDirectory: true)
  }

  func lookup(_ id: String) -> AerialAsset? {
    let dir = folder(id)
    guard let bytes = try? Data(contentsOf: dir.appendingPathComponent("info.json")),
      let info = try? JSONDecoder().decode(AerialAsset.self, from: bytes),
      info.width > 0, info.height > 0,
      ["native.mov", "native.png"].allSatisfy({ name in
        let url = dir.appendingPathComponent(name)
        guard let values = try? url.resourceValues(forKeys: [.fileSizeKey, .isRegularFileKey])
        else { return false }
        return values.isRegularFile == true && (values.fileSize ?? 0) > 0
      })
    else { return nil }
    return info
  }

  // A single app instance owns this directory. Recover incomplete imports on restart.
  func sweep() {
    let files =
      (try? FileManager.default.contentsOfDirectory(at: root, includingPropertiesForKeys: nil))
      ?? []
    for url in files where url.lastPathComponent.hasPrefix(".encoding-") {
      if UUID(uuidString: String(url.lastPathComponent.dropFirst(".encoding-".count))) != nil {
        try? FileManager.default.removeItem(at: url)
      }
    }
  }

  @available(macOS 26, *)
  func prepare(id: String, source: URL, progress: @escaping @Sendable (Double) -> Void)
    async throws -> AerialAsset
  {
    if let ready = lookup(id) { return ready }
    let manager = FileManager.default
    let processor = VideoProcessor()
    try await processor.validate(source: source)
    let size = try await processor.sourceDisplaySize(for: source)
    let options = ConversionOptions(quality: .high)
    let required = requiredImportStorageBytes(sourceSize: size, options: options)
    let scratch = root.appendingPathComponent(".encoding-" + UUID().uuidString)
    try manager.createDirectory(at: scratch, withIntermediateDirectories: true)
    defer { try? manager.removeItem(at: scratch) }
    let free = try scratch.resourceValues(forKeys: [.volumeAvailableCapacityKey])
      .volumeAvailableCapacity
    guard let free, Int64(free) >= required + 512 * 1024 * 1024 else { throw AerialFailure.disk }
    try Task.checkCancellation()
    let mov = scratch.appendingPathComponent("native.mov")
    let pixels = try await processor.makeNativeMOV(
      from: source, destination: mov, options: options, progress: progress)
    try await processor.generateThumbnail(
      from: mov, destination: scratch.appendingPathComponent("native.png"))
    let info = AerialAsset(id: UUID(), width: Int(pixels.width), height: Int(pixels.height))
    try JSONEncoder().encode(info).write(
      to: scratch.appendingPathComponent("info.json"), options: .atomic)
    try Task.checkCancellation()
    let dest = folder(id)
    if manager.fileExists(atPath: dest.path) {
      if let ready = lookup(id) { return ready }
      try manager.removeItem(at: dest)
    }
    try manager.moveItem(at: scratch, to: dest)
    return info
  }
}
