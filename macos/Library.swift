import AVFoundation
import AppKit
import ImageIO
import UniformTypeIdentifiers

let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
  .appendingPathComponent("Video Wallpaper", isDirectory: true)
let mediaDir = support.appendingPathComponent("Media", isDirectory: true)
let libraryURL = support.appendingPathComponent("playlist.json")
let backupURL = support.appendingPathComponent("previous.plist")
let fm = FileManager.default
struct Media: Codable {
  var id: String
  var title: String
  var file: String
  var video: URL { mediaDir.appendingPathComponent(file) }
  var still: URL { mediaDir.appendingPathComponent(id + ".jpg") }
  static func copy(from source: URL, title: String? = nil) throws -> Media {
    try fm.createDirectory(at: mediaDir, withIntermediateDirectories: true)
    let id = UUID().uuidString
    let item = Media(
      id: id, title: title ?? source.deletingPathExtension().lastPathComponent,
      file: id + "." + source.pathExtension.lowercased())
    try fm.copyItem(at: source, to: item.video)
    do {
      let asset = AVURLAsset(url: item.video)
      let generator = AVAssetImageGenerator(asset: asset)
      generator.appliesPreferredTrackTransform = true
      generator.maximumSize = CGSize(width: 4096, height: 4096)
      let frame = try generator.copyCGImage(
        at: CMTime(seconds: 0.25, preferredTimescale: 600), actualTime: nil)
      guard
        let dest = CGImageDestinationCreateWithURL(
          item.still as CFURL, UTType.jpeg.identifier as CFString, 1, nil)
      else { throw CocoaError(.fileWriteUnknown) }
      CGImageDestinationAddImage(
        dest, frame, [kCGImageDestinationLossyCompressionQuality: 0.94] as CFDictionary)
      guard CGImageDestinationFinalize(dest) else { throw CocoaError(.fileWriteUnknown) }
    } catch {
      try? fm.removeItem(at: item.video)
      try? fm.removeItem(at: item.still)
      throw error
    }
    return item
  }
}
func readLibrary(
  from url: URL = libraryURL, selectedID: String? = nil, legacyIndex: Int = 0
) throws -> (items: [Media], index: Int?) {
  let data: Data
  do {
    data = try Data(contentsOf: url)
  } catch CocoaError.fileReadNoSuchFile {
    return ([], nil)
  }
  let items = try JSONDecoder().decode([Media].self, from: data)
  // Resolve legacy numeric selections before removing missing files.
  let id = selectedID ?? (items.indices.contains(legacyIndex) ? items[legacyIndex].id : nil)
  let directory = url.deletingLastPathComponent().appendingPathComponent("Media")
  let available = items.filter {
    UUID(uuidString: $0.id) != nil && ["mp4", "m4v", "mov"].contains($0.video.pathExtension)
      && $0.file == $0.id + "." + $0.video.pathExtension
      && fm.fileExists(atPath: directory.appendingPathComponent($0.file).path)
  }
  return (available, available.firstIndex { $0.id == id })
}
func saveLibrary(_ entries: [Media]) throws {
  try fm.createDirectory(at: mediaDir, withIntermediateDirectories: true)
  try JSONEncoder().encode(entries).write(to: libraryURL, options: .atomic)
}
func laptop() -> NSScreen? {
  NSScreen.screens.first { screen in
    guard let id = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber
    else { return false }
    return CGDisplayIsBuiltin(id.uint32Value) != 0
  } ?? (NSScreen.screens.count == 1 ? NSScreen.screens.first : nil)
}
func isOurs(_ url: URL) -> Bool {
  url.deletingLastPathComponent().standardizedFileURL.path == mediaDir.standardizedFileURL.path
    && url.pathExtension == "jpg"
}
func applyStill(_ media: Media, force: Bool = false) throws {
  let ws = NSWorkspace.shared
  guard let screen = selectedDisplay(), let previous = ws.desktopImageURL(for: screen),
    force || previous.standardizedFileURL != media.still.standardizedFileURL,
    fm.fileExists(atPath: media.still.path)
  else { return }
  if !isOurs(previous) {
    let options = (ws.desktopImageOptions(for: screen) ?? [:]).reduce(into: [String: Any]()) {
      $0[$1.key.rawValue] = $1.value
    }
    let data = try NSKeyedArchiver.archivedData(
      withRootObject: ["url": previous.absoluteString, "options": options],
      requiringSecureCoding: true)
    try data.write(to: originalURL(for: screen), options: .atomic)
  }
  try ws.setDesktopImageURL(
    media.still, for: screen,
    options: [
      .imageScaling: NSImageScaling.scaleProportionallyUpOrDown.rawValue,
      .allowClipping: !UserDefaults.standard.bool(forKey: "fit"), .fillColor: NSColor.black,
    ])
}
func restoreStill() throws {
  let ws = NSWorkspace.shared
  guard let screen = selectedDisplay(), let previous = ws.desktopImageURL(for: screen),
    fm.fileExists(atPath: originalURL(for: screen).path)
  else { return }
  if isOurs(previous) {
    let bytes = try Data(contentsOf: originalURL(for: screen))
    let dict =
      try NSKeyedUnarchiver.unarchivedObject(
        ofClasses: [NSDictionary.self, NSString.self, NSColor.self, NSNumber.self, NSData.self],
        from: bytes) as? [String: Any]
    guard let path = dict?["url"] as? String, let url = URL(string: path), url.isFileURL else {
      throw CocoaError(.fileReadCorruptFile)
    }
    let options = (dict?["options"] as? [String: Any] ?? [:]).reduce(
      into: [NSWorkspace.DesktopImageOptionKey: Any]()
    ) { $0[NSWorkspace.DesktopImageOptionKey(rawValue: $1.key)] = $1.value }
    try ws.setDesktopImageURL(url, for: screen, options: options)
  }
  // Another Space can still use our still frame after this one is restored.
  // Keep the last source until an external desktop image replaces it.
}
