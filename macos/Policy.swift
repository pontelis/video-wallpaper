import Foundation

struct PowerStatus {
  let battery: Bool
  let level: Int?

  func suspends(mode: Int) -> Bool {
    guard battery else { return false }
    return mode == 2 || (mode == 1 && (0...20).contains(level ?? 101))
  }
}
func nextIndex(_ current: Int, _ count: Int, _ delta: Int, shuffle: Bool) -> Int {
  guard count > 1 else { return 0 }
  let offset = shuffle && delta > 0 ? Int.random(in: 1..<count) : delta
  return (current + count + offset) % count
}
