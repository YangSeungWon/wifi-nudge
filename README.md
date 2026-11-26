# WifiNudge

**English** · [한국어](README.ko.md)

> A macOS utility that nudges you to switch when you're stuck on a weak or laggy Wi-Fi network.

macOS only looks for another network once the current one is nearly dead, so your Mac often keeps clinging to a weak access point even when a much stronger one is right next to you. This happens a lot in homes, labs and offices that use several routers with different network names.

WifiNudge checks every 30 seconds. When **your current connection is weak or laggy and another of your networks is clearly better**, it shows a prompt so you can switch with one click.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/picker-en-dark.png">
  <img src="docs/picker-en.png" width="500" alt="Prompt window: the recommended network is highlighted, with other candidates and signal strength listed">
</picture>

## Features

- Highlights the recommended network and shows signal strength. You can also pick a different candidate.
- The prompt window shows even when Focus mode is on (Return to switch, Esc to ignore, closes automatically after 90 s).
- Adjustable thresholds. The default is "current signal below -55 dBm and another network at least 15 dB stronger".
- **2.4GHz penalty**: 2.4GHz gets more interference, so it counts 5 dB weaker at the same signal strength.
- **Checks response time too**: prompts if router ping is ≥ 100 ms or packet loss is ≥ 15% twice in a row, even when the signal looks strong.
- Imports Wi-Fi passwords that are already saved in macOS, so you never type them.
- Switches you away from school/work login networks (eduroam, etc.).
- **Never connects to an unencrypted network with a matching name** (possible spoof).
- English, 한국어, 日本語 and 简体中文. Follows your system language.

## Install

**Download**: get `WifiNudge-x.y.z.zip` from [Releases](../../releases), unzip it and move `WifiNudge.app` to `/Applications`.

**Homebrew** (coming soon)
```sh
brew install --cask wifinudge
```

Requires macOS 13 (Ventura) or later. Runs on both Apple Silicon and Intel. Signed with Developer ID and notarized by Apple.

## First-run setup

Open the app and follow the setup window from top to bottom.

1. **Location permission**: macOS only shows Wi-Fi names to apps with location permission. WifiNudge never uses or stores your location.
2. **Networks**: pick two or more networks to switch between.
3. **Import passwords**: copies the Wi-Fi passwords saved in macOS. macOS asks for your login password once per network.
4. **Turn on background checking**: registers a login item, which you can also see under *System Settings → General → Login Items*.

To change settings later, just open the app again.

## Security & privacy

- Imported Wi-Fi passwords are stored in your login keychain as items **only WifiNudge can read**. If another program tries to read them, macOS asks you first.
- Passwords are never passed as command-line arguments, so they never show up in process listings.
- Before switching, WifiNudge checks that the target uses WPA/WPA2/WPA3 Personal security. It refuses open networks that share the name.
- Response time is measured by pinging your **router (default gateway)**. It falls back to `1.1.1.1` only when the router ignores ping. There is no other outbound traffic. Settings and logs stay in `~/Library/Application Support/WifiNudge/`.

## Uninstall

Click **Uninstall WifiNudge…** at the bottom of the setup window. It removes the login item, the stored password copies and the settings, then moves the app to the Trash. Wi-Fi networks saved in macOS are left untouched.

## Build

```sh
scripts/build.sh                      # development build (ad-hoc signed) → build/WifiNudge.app
SIGN_ID="Developer ID Application: …" NOTARY_PROFILE=… scripts/release.sh   # sign + notarize → dist/
```

Only the Xcode command line tools (Swift 5.9+) are needed.

**Translations**: edit `scripts/l10n_strings.py` and run it to regenerate `Resources/*.lproj`. To refresh the screenshots, run `build/WifiNudge.app/Contents/MacOS/WifiNudge render-demo docs -AppleLanguages "(en)"`. The screenshots use placeholder network names.

## Limitations

- Switching *into* school/work login (802.1X) networks is not supported yet.

## License

MIT
