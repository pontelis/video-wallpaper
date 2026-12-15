import Foundation

// Only a missing playlist means a new installation. Corrupt data must surface
// as an error so the app can stop imports before copying new videos.
let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
let folder = root.appendingPathComponent("Media")
let playlist = root.appendingPathComponent("playlist.json")
try fm.createDirectory(at: folder, withIntermediateDirectories: true)
defer { try? fm.removeItem(at: root) }
let empty = try readLibrary(from: playlist)
precondition(empty.items.isEmpty)
try Data("[]".utf8).write(to: playlist)
let valid = try readLibrary(from: playlist)
precondition(valid.items.isEmpty)
let damaged = Data("[{".utf8)
try damaged.write(to: playlist)
do {
  _ = try readLibrary(from: playlist)
  fatalError("Corrupt playlist was accepted")
} catch is DecodingError {}
let preserved = try Data(contentsOf: playlist)
precondition(preserved == damaged)

let clips = ["A", "B", "C"].map { title in
  let id = UUID().uuidString
  return Media(id: id, title: title, file: id + ".mp4")
}
try JSONEncoder().encode(clips).write(to: playlist)
for clip in clips.dropFirst() { try Data([0]).write(to: folder.appendingPathComponent(clip.file)) }
let migrated = try readLibrary(from: playlist, legacyIndex: 1)
precondition(migrated.items.map { $0.title } == ["B", "C"] && migrated.index == 0)
let restored = try readLibrary(from: playlist, selectedID: clips[2].id, legacyIndex: 0)
precondition(restored.index == 1)
let missing = try readLibrary(from: playlist, selectedID: clips[0].id)
precondition(missing.index == nil)

for level in [nil, -1, 0, 10, 20, 21, 100] as [Int?] {
  for battery in [true, false] {
    let p = PowerStatus(battery: battery, level: level)
    precondition(!p.suspends(mode: 0))
    precondition(p.suspends(mode: 1) == (battery && (0...20).contains(level ?? 101)))
    precondition(p.suspends(mode: 2) == battery)
  }
}
for n in 1...20 {
  for i in 0..<n {
    precondition(nextIndex(i, n, 1, shuffle: false) == (i + 1) % n)
    precondition(nextIndex(i, n, -1, shuffle: true) == (i + n - 1) % n)
    let j = nextIndex(i, n, 1, shuffle: true)
    precondition((0..<n).contains(j) && (n == 1 || i != j))
  }
}
print("Swift playlist and playback policy checks passed")
