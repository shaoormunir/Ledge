// Optional, one-time setup for the packaged Ledge build.
// Run from the repository root. Use --apply only before the app's first launch.
import Foundation

typealias Profile = [String: Any]
let destination = "iTerm2-Dropdown"
let profilesKey = "New Bookmarks"
let defaultKey = "Default Bookmark Guid"
let defaults = UserDefaults.standard
let args = Array(CommandLine.arguments.dropFirst())

func stop(_ message: String) -> Never {
    FileHandle.standardError.write(Data((message + "\n").utf8))
    exit(1)
}

guard args.isEmpty || args == ["--apply"] else {
    stop("Usage: swift tools/prepare-profiles.swift [--apply]")
}
guard defaults.persistentDomain(forName: destination)?.isEmpty != false else {
    stop("Dropdown preferences already exist. Use Settings to edit your profiles.")
}
let template = URL(fileURLWithPath: "plists/DefaultBookmark.plist")
guard var regular = try PropertyListSerialization.propertyList(from: Data(contentsOf: template),
                                                               format: nil) as? Profile else {
    stop("Could not read the built-in profile.")
}

// Start with the checked-in template. Copy appearance and terminal behavior from the default
// profile. Commands, paths, key bindings, triggers and environment stay local.
let original = defaults.persistentDomain(forName: "com.googlecode.iterm2") ?? [:]
let profiles = original[profilesKey] as? [Profile] ?? []
let source = profiles.first { ($0["Guid"] as? String) == (original[defaultKey] as? String) } ?? profiles.first
let appearance: Set<String> = [
    "Normal Font", "Non Ascii Font", "Use Non-ASCII Font", "ASCII Ligatures",
    "Horizontal Spacing", "Vertical Spacing", "Use Separate Colors for Light and Dark Mode",
    "Transparency", "Blur", "Blur Radius", "Only The Default BG Color Uses Transparency",
    "Minimum Contrast", "Use Bright Bold", "Cursor Type", "Blinking Cursor",
    "Terminal Type", "Scrollback Lines", "Silence Bell", "Visual Bell", "Flashing Bell",
    "Reduce Flicker", "Left Margin", "Right Margin", "Top Margin", "Bottom Margin",
    "Show Rich Tab Content", "ASCII Anti Aliased", "Non-ASCII Anti Aliased"
]
for (key, value) in source ?? [:] {
    if appearance.contains(key) || (key.contains("Color") && value is [String: Any] &&
                                    regular[key] != nil) {
        regular[key] = value
    }
}
let guid = UUID().uuidString
regular["Guid"] = guid
regular["Name"] = "Regular"
regular["Columns"] = source?["Columns"] as? Int ?? 100
regular["Show Mark Indicators"] = false
regular["Load Shell Integration Automatically"] = true
var dropdown = regular
let shortcut: Profile = [
    "Name": "Dropdown", "Guid": UUID().uuidString, "Window Type": 2,
    "Width Percentage": -1, "Columns": 180, "Height Percentage": 60,
    "Screen": -2, "Space": -1, "Has Hotkey": true,
    "HotKey Key Code": 50, "HotKey Characters": "`", "HotKey Characters Ignoring Modifiers": "`",
    "HotKey Modifier Flags": (1 << 18) | (1 << 19), // Control + Option
    "HotKey Window AutoHides": true, "HotKey Window Animates": true,
    "HotKey Window Floats": true, "HotKey Window Reopens On Activation": false
]
dropdown.merge(shortcut) { _, new in new }
if let top = profiles.first(where: {
    ($0["Has Hotkey"] as? Bool) == true && [2, 9].contains($0["Window Type"] as? Int ?? -1)
}) {
    for key in ["Left Margin", "Right Margin", "Top Margin", "Bottom Margin"] {
        if let value = top[key] as? Int { dropdown[key] = value }
    }
}
let plan: Profile = [
    defaultKey: guid, profilesKey: [regular, dropdown],
    "TerminalMargin": 12, "TerminalVMargin": 8, "HotkeyTermAnimationDuration": 0.30
]
guard PropertyListSerialization.propertyList(plan, isValidFor: .binary) else {
    stop("Invalid preferences. No changes made.")
}
print(source == nil ? "Using built-in appearance." : "Using the local iTerm2 profile appearance.")
print("Regular and Dropdown • Control + Option + grave • 180 columns × 60% • auto-hide")
if args.isEmpty {
    print("Preview only. Use --apply before first launch to create the two profiles.")
} else {
    defaults.setPersistentDomain(plan, forName: destination)
    guard defaults.synchronize(), defaults.persistentDomain(forName: destination)?[defaultKey] as? String == guid else {
        stop("Could not verify saved preferences.")
    }
    print("Saved preferences in \(destination).")
}
