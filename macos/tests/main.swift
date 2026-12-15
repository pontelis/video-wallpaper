import Foundation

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
print("Swift playback policy checks passed")
