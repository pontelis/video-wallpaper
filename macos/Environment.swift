import AppKit
import IOKit.ps

func powerStatus() -> PowerStatus {
  guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
    IOPSGetProvidingPowerSourceType(info)?.takeUnretainedValue() as String? == "Battery Power"
  else {
    return PowerStatus(battery: false, level: nil)
  }
  let sources = IOPSCopyPowerSourcesList(info).takeRetainedValue() as NSArray
  for source in sources {
    guard
      let entry = IOPSGetPowerSourceDescription(info, source as CFTypeRef)?.takeUnretainedValue()
        as? [String: Any],
      let cap = entry["Current Capacity"] as? Int, let total = entry["Max Capacity"] as? Int,
      total > 0
    else { continue }
    return PowerStatus(battery: true, level: Int((100 * Double(cap) / Double(total)).rounded()))
  }
  return PowerStatus(battery: true, level: nil)
}

let catalog: [String: [String: String]] = {
  guard let path = Bundle.main.url(forResource: "locales", withExtension: "json"),
    let data = try? Data(contentsOf: path)
  else { return [:] }
  return (try? JSONDecoder().decode([String: [String: String]].self, from: data)) ?? [:]
}()

func translated(_ key: String) -> String {
  let id = UserDefaults.standard.string(forKey: "language") ?? "system"
  let codes = id == "system" ? Locale.preferredLanguages : [id]
  for code in codes {
    let short = String(code.prefix(2)).lowercased()
    if let text = catalog[short]?[key] { return text }
  }
  return catalog["en"]?[key] ?? key
}

extension NSScreen {
  var screenID: String {
    guard let id = deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? NSNumber else {
      return localizedName
    }
    guard let uuid = CGDisplayCreateUUIDFromDisplayID(id.uint32Value)?.takeRetainedValue() else {
      return id.stringValue
    }
    return CFUUIDCreateString(nil, uuid) as String
  }
}

// Mission Control stills retain their single-display scope even when video spans all screens.
func backdropDisplay() -> NSScreen? {
  let id = UserDefaults.standard.string(forKey: "display") ?? "auto"
  if id != "auto" { return NSScreen.screens.first { $0.screenID == id } }
  return laptop() ?? NSScreen.screens.first
}
func originalURL(for screen: NSScreen) -> URL {
  let path = support.appendingPathComponent("previous-" + screen.screenID + ".plist")
  if !fm.fileExists(atPath: path.path), screen == laptop(), fm.fileExists(atPath: backupURL.path) {
    try? fm.copyItem(at: backupURL, to: path)
  }
  return path
}
