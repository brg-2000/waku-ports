# Celeste Pack 1.0.0 for Waku

Community customizations of Celeste on Windows, maintained by **brg-2000**.
An independent project based on [waku-ports](https://github.com/JanDeDobbeleer/waku-ports),
a port of [Caelestia](https://github.com/caelestia-dots/shell) for the
[Waku](https://github.com/JanDeDobbeleer/waku) engine. The Waku engine is not bundled.

[Français](README.fr.md) · [Changes](CHANGELOG.md) · [Build](BUILD.md) ·
[Licenses and credits](THIRD-PARTY-NOTICES.md) · [MediaBridge privacy](extension/PRIVACY.md)

## Features

- French localization, palette and Material You variant selection, light/dark actions.
- Pinned apps in the sidebar with context menus, grouping and previews.
- Persistent bar for maximized windows; automatic hiding in true fullscreen with edge reveal.
- Local agenda and calendar.
- Wi-Fi radio toggle and Windows Settings shortcut in quick controls.
- LRCLIB lyric search, synchronized lyrics or plain text when available.
- Optional MediaBridge extension for Deezer album names in Zen.

## Requirements

- Windows 11 x64 (tested build 26300), Windows PowerShell 5.1 x64.
- Official Waku MSIX **0.13.4.0** (required by the installer).
- Celeste port from waku-ports, exact commit
  `ab6a4970e87b80f33adb90730635ac0c210569e8`.
  An already customized copy matching the 36 payload hashes is accepted as well.
- The self-contained Wi-Fi helper bundles .NET 10.0.16; no separate SDK needed to run it.
- Extension tested in Zen; its signed Gecko manifest requires version 140 or newer.
  Other browsers and engine versions were not all tested.

Other ports (Octalia, Nomarchy, etc.) are not supported. Engine or port updates may
break compatibility. Do not bypass a reported conflict.

## Install

1. Install the tested official Waku engine from [its releases](https://github.com/JanDeDobbeleer/waku/releases).
2. Obtain the pinned port; for example, clone into a **new** directory:

   ```powershell
   git clone https://github.com/JanDeDobbeleer/waku-ports.git "$env:USERPROFILE\Documents\waku-ports"
   git -C "$env:USERPROFILE\Documents\waku-ports" checkout --detach ab6a4970e87b80f33adb90730635ac0c210569e8
   ```

   Follow the upstream port's README for its requirements, fonts and initial startup.
   If a port already exists, do not overwrite it; check that installation first.
3. Extract the complete pack separately from the port. Open ordinary Windows PowerShell
   (no administrator rights); adjust both paths:

   ```powershell
   $ports = "$env:USERPROFILE\Documents\waku-ports"
   $celeste = "$ports\celeste"
   $pack = "C:\path\Celeste-Pack-1.0.0"
   cd $pack
   powershell.exe -NoProfile -ExecutionPolicy Bypass -File ".\Celeste-Pack.ps1" -Action Check -CelesteRoot $celeste
   ```

   Check is read-only. Expect CHECK OK, 44 planned operations, and 12 verified license documents.
   If a conflict is reported, stop and preserve your files. Execution policy is overridden for
   this child process only.
4. Back up the port. Read the relevant licenses under `licenses/`, especially the
   [Microsoft Windows SDK terms](licenses/windows-sdk/sdk_license.rtf).
   Acceptance concerns the Microsoft SDK components of CelesteWifi only, not the GPL-covered port.
5. Quit Waku and wait for its helpers to exit; close Zen and Firefox completely:

   ```powershell
   wakuc --config-home $celeste quit
   ```

   **Only if you accept the Microsoft terms after reading them**, run:

   ```powershell
   powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$pack\Celeste-Pack.ps1" -Action Install -ApplyChanges -AcceptWindowsSdkLicense -CelesteRoot $celeste
   ```

   If you decline, omit the acceptance switch: installation is refused.
   Open-source files remain separately available.
6. Start the port:

   ```powershell
   cd $ports
   powershell.exe -NoProfile -ExecutionPolicy Bypass -File ".\start.ps1" -Port celeste -Log
   ```

   Existing language, favorites, agenda and palette preferences are retained. The installer
   merges only `general.showOverFullscreen`, `bar.persistent` and `bar.showOnHover`.
   French translations are available; the pack does not force a language.
7. Optional: install the signed `extension/Celeste-Media-Bridge-1.0.0.xpi` manually via
   Zen's add-on manager. Open Deezer and check the native host in the extension menu.
   Do not modify the XPI. The installer does not install or remove browser add-ons.

## Use

Alt+Space opens the launcher. Use `>light` or `>dark` to change appearance (the actions also
set Windows mode); `>scheme ` and `>variant ` browse palettes and variants (trailing space).
Right-click recognized apps in the bar to pin or unpin them. The Wi-Fi toggle needs a
compatible radio and Windows radio permission. Lyrics depend on track metadata and LRCLIB
availability. MediaBridge supplements Deezer only in a compatible browser.

## Uninstall

Close Waku, Zen and Firefox as above. Run:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$pack\Celeste-Pack.ps1" -Action Uninstall -ApplyChanges -CelesteRoot $celeste
```

The installer restores prior managed files and native messaging registration, removes its new
files, and selectively restores the three configuration fields if they were unchanged by you.
It preserves other personal preferences. Changes to other managed files or the registry
cause restoration to stop rather than overwrite your edits. An already customized installation
is restored to its prior state, not the original upstream state. The signed extension may be
removed manually if desired; local agenda and media data are not removed. Restoration does
not require acceptance of the SDK terms.

A private recovery journal is kept at `%LOCALAPPDATA%\CelestePack\restore`.
Never delete it manually. If an operation is interrupted, preserve its journal and backups
and request help instead of repeating an installation blindly. One active pack per Windows
user; the native host is shared.

## Privacy and licensing

Agenda and MediaBridge metadata are stored locally. A user-configured remote calendar feed
may be fetched; lyric lookup sends relevant track metadata to LRCLIB. Logs may contain
private information. Never publish personal settings, agenda URLs, logs, caches, or backups.
See the [MediaBridge privacy notice](extension/PRIVACY.md).

GPL-3.0 applies to the Celeste port/customizations and installer; MIT to original
CelesteWifi and MediaBridge code. Embedded Microsoft binaries retain their own licenses.
See [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md) and full licenses. No warranty.

Release 1.0.0 passed the final Windows installation and 13 functional checks on the tested
configuration. See VALIDATION.md for the evidence and limitations. The internal code manifest
retains its frozen RC1 identifier and original hashes; this does not change the pack version.
