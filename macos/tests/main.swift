import Foundation

// Only a missing playlist means a new installation. Corrupt data must surface
// as an error so the app can stop imports before copying new videos.
let playlist = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
defer { try? FileManager.default.removeItem(at: playlist) }
let empty = try readLibrary(from: playlist)
precondition(empty.isEmpty)
try Data("[]".utf8).write(to: playlist)
let valid = try readLibrary(from: playlist)
precondition(valid.isEmpty)
let damaged = Data("[{".utf8)
try damaged.write(to: playlist)
do {
  _ = try readLibrary(from: playlist)
  fatalError("Corrupt playlist was accepted")
} catch is DecodingError {}
let preserved = try Data(contentsOf: playlist)
precondition(preserved == damaged)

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
