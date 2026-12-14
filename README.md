<img src="images/AppIcon/Ledge.png" width="112" alt="Ledge app icon">

# Ledge

Ledge is an independent build of iTerm2 for macOS with a top-edge hotkey terminal. Press a shortcut and the terminal slides down from the top of the display. The top corners are square, the bottom corners are rounded, and the window can hide when you click away.

[Builds](https://github.com/shaoormunir/iTerm2-Dropdown/actions/workflows/dropdown.yml) · [Changes from iTerm2](https://github.com/shaoormunir/iTerm2-Dropdown/compare/cd0e2058186d69b6610a6d1ff12df170f5c90bd0...dropdown) · [Upstream project](https://github.com/gnachman/iTerm2) · [License](LICENSE)

**Unofficial fork** based on [iTerm2 v3.7.10](https://github.com/gnachman/iTerm2/tree/v3.7.10). The `dropdown` branch contains the changes. The official iTerm2 downloads and the upstream `master` branch do not include them.

## What changes

| Feature | Behavior |
| --- | --- |
| Window shape | Top-edge hotkey windows use a borderless frame with a 12-point radius on the two lower corners. Floating dropdowns cover the menu bar within their width. Screens with a camera cutout keep their safe top inset. |
| Motion | Core Animation slides the terminal content while the window and grid stay fixed. The slide eases into place. Closing takes 70% of the opening baseline. You can set the two durations independently. |
| Multiple displays | Use the profile size everywhere or give individual displays their own width and height. The terminal stays horizontally centered. |
| Appearance | The fork uses iTerm2's profile colors, fonts, transparency and blur. There is no forced color scheme. |
| Other windows | Regular windows, ordinary top-aligned windows and hotkeys on other edges keep the upstream frame and animation behavior. |

The optional setup uses 180 columns and 60% height. This keeps the prompt closer to the middle of a super ultrawide display. iTerm2 limits the column-based width to the available space on smaller screens.

## Build a separate copy

Use a Mac with full Xcode, its Metal toolchain and the dependencies described in the [upstream build instructions](README.upstream.md#build-from-source). The [pinned Xcode build](last-xcode-version) matches the bundled libraries. If you use a different version, rebuild the dependencies as shown below. The command below reuses the checked-in SF Symbols source so you can build without installing the SF Symbols app. Review the upstream `make setup` target before using it, since it can install software and change the selected Xcode.

```bash
git clone --branch dropdown --recurse-submodules https://github.com/shaoormunir/iTerm2-Dropdown.git
cd iTerm2-Dropdown
# If xcode-select points to CommandLineTools, choose Xcode for this shell.
export DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer
make doctor
xcrun metal --version || xcodebuild -downloadComponent MetalToolchain
tools/test-dropdown.sh
export BUILD_DIR="$PWD/tmp/products"
if ! xcodebuild -version | diff -q last-xcode-version -; then
    make USE_BUNDLED_SYMBOLS=1 paranoid-deps || exit 1
fi
package_dir=$(mktemp -d)
tools/build-ledge.sh &&
    tools/package-dropdown.sh "$BUILD_DIR/Deployment/iTerm2.app" "$package_dir" &&
    open -R "$package_dir/Ledge.app"
```

Finder reveals **Ledge.app**. Move it to Applications before launching. Packaging uses a temporary directory because cloud-synced folders can add Finder metadata that breaks signing. The packager refuses to overwrite an existing copy. Keep the original iTerm2 installed. Launch the packaged app after the optional setup below. The intermediate `iTerm2.app` still has the upstream identifier.

[GitHub Actions](https://github.com/shaoormunir/iTerm2-Dropdown/actions/workflows/dropdown.yml) also builds on Apple silicon. A successful build of the feature code produces the `Ledge-arm64` artifact, retained for seven days. Check the commit before downloading. Extract the artifact and the app archive inside it. The native Deployment build is optimized and ad-hoc signed for local use and has no Developer ID signature or Apple notarization. If macOS blocks the download, build from reviewed source locally.

### Upgrading from iTerm2 Dropdown

Quit the previous custom build before opening Ledge. Both use the same preferences suite and hotkey. Existing users can skip the profile setup. To match a previous iTerm2 configuration, compare **Profiles → Terminal** for the terminal type and scrollback, and **Profiles → Terminal → Notifications** for bell behavior. The official iTerm2 installation stays separate.

## Set up the shortcut

### Option A · Before the first launch

From the repository root, preview the two new profiles, then create them if the preview looks right.

```bash
swift tools/prepare-profiles.swift
swift tools/prepare-profiles.swift --apply
```

The [setup script](tools/prepare-profiles.swift) starts from the bundled profile. It copies selected colors, fonts, blur, terminal type, scrollback and bell settings from the local default profile. It also uses the margins from the first top hotkey profile, if available. It creates **Regular** and **Dropdown** with matching colors and fonts, hides shell mark indicators, and enables shell integration. It leaves the original preferences alone and stops if the fork already has settings. No profile data is sent to GitHub.

Open **Ledge** and press **Control + Option + grave accent** (the key above Tab on a US keyboard). Click another app to hide it. This shortcut lets you keep using Command + grave accent in the official app. To use Command + grave accent here, release it in the other app first, then change the shortcut under **Settings → Profiles → Keys → Configure Hotkey Window**.

### Option B · Configure an existing profile

1. Under **Settings → Profiles**, duplicate your regular profile and name it **Dropdown**.
2. Under **Window**, choose **Top of Screen**. Try 180 columns, 60% height and **Screen with Cursor**. Choose the same colors, transparency and blur as your regular profile.
3. Under **Keys**, enable **A hotkey opens a dedicated window with this profile**. Choose **Configure Hotkey Window** and record a free shortcut.
4. Enable **Animate showing and hiding** and **Floating window**. Leave **Pin hotkey window** and **Automatically reopen on app reactivation** unchecked for click-away hiding.

## Tune motion and display size

Quit the fork before writing settings and reopen it afterwards. Durations are seconds from 0 through 2. Without overrides, opening uses iTerm2's hotkey animation duration and closing uses 70% of that value. The optional setup uses 0.30 and 0.21 seconds.

```bash
defaults write iTerm2-Dropdown DropdownOpenDuration -float 0.24
defaults write iTerm2-Dropdown DropdownCloseDuration -float 0.16
```

List the exact display names, then substitute your names in the example. Each pair gives width and height as percentages of usable space, both from 10 through 100. The command replaces the full list of overrides.

```bash
swift -e 'import AppKit; NSScreen.screens.forEach { print($0.localizedName) }'
swift -e 'import Foundation
let preferences = UserDefaults(suiteName: "iTerm2-Dropdown")!
preferences.set(["Studio Display": [80, 65], "Odyssey G9": [45, 60]], forKey: "DropdownDisplaySizes")
_ = preferences.synchronize()'
```

Displays with identical names share an override. Unlisted displays and invalid pairs fall back to the profile. To restore the profile behavior, remove the keys you set.

```bash
defaults delete iTerm2-Dropdown DropdownOpenDuration
defaults delete iTerm2-Dropdown DropdownCloseDuration
defaults delete iTerm2-Dropdown DropdownDisplaySizes
```

## Testing and limitations

On December 14, 2026, the optimized Deployment app built locally on Apple silicon with Xcode 27.2. The standalone checks and nine native window tests passed. They verify top alignment, interrupted slides, window styles, the corner mask and keyboard focus. Animation smoothness and blur still need a visual check on the target display.

- `tools/test-dropdown.sh` runs Objective-C checks for layer clipping and restoration, animation curves and timing, and display sizing. It needs macOS Command Line Tools. The tests also cover top alignment and slide direction.
- After building with full Xcode, run `tools/run_tests.expect ModernTests/DropdownSlideTests ModernTests/DropdownWindowTests ModernTests/WindowStyleChangeFocusTests` for native window and focus checks. These tests create temporary windows in iTerm2's test host.
- For a visual check, open the hotkey window on each display, confirm keyboard focus and the two lower curves, click away, then reopen. Resize the window and compare a regular window and a side hotkey. Check blur and full-screen transitions on your own macOS version.
- Disable **Floating window** to leave the menu bar exposed. The slide keeps the profile blur, window shadow and text opacity constant. The decorative outline stays off to avoid a second rounded stroke. macOS **Reduce Motion** skips the slide.
- The packaged build uses `org.shaoormunir.iterm2.dropdown`, the `iTerm2-Dropdown` defaults suite and separate session socket names. It still uses your normal shell and dotfiles. It registers iTerm2 document types and terminal URL schemes. To opt in as the macOS default terminal, open the app menu and choose **Make iTerm2 Default Term**. The menu item retains its upstream name.
- Scheduled upstream update checks are skipped in the packaged app. For updates, review new commits, update the submodules and rebuild. To switch back, quit the fork and open your original app. Removing the separate app leaves its preferences available for a later build.

## Project and credits

George Nachman and the [iTerm2 contributors](https://github.com/gnachman/iTerm2/graphs/contributors) maintain iTerm2. This fork is independent. See the [original README](README.upstream.md), [upstream documentation](https://iterm2.com/documentation.html), [license](LICENSE) and [additional notices](README.license). The inherited sponsorship links support the upstream project.

For maintenance, start with [window selection](sources/TerminalView/PseudoTerminal+WindowStyle.m), [corner and size helpers](sources/TerminalView/iTermDropdown.h), [animation](sources/Hotkey/iTermProfileHotKey.m) and [packaging](tools/package-dropdown.sh). The [icon build](tools/ledge-icon.sh) applies a [graphite and champagne palette](images/AppIcon/Ledge.json) to a temporary copy of the original iTerm2 release icon. Claude Code generated the palette and cursor shape. The [cursor](images/AppIcon/LedgeCursor.svg) ends in a small downward arrow. While running, [Ledge draws the Dock tile](sources/AppKit/iTermSuiteDockTileView.swift) directly from the packaged `LedgeArrow.icns` so an older cached cursor cannot replace the arrow. The original bezel, dollar sign and credits stay intact. Keep generated libraries, user preferences and local build products out of commits. Report fork-specific issues here and include your macOS version, display layout and steps to reproduce. Remove private terminal text from screenshots and logs.
