# Celeste Pack 1.0.0 — community source branch

Maintained by **brg-2000**. This branch is based on [JanDeDobbeleer/waku-ports](https://github.com/JanDeDobbeleer/waku-ports), commit `ab6a4970e87b80f33adb90730635ac0c210569e8`. It targets Waku MSIX 0.13.4.0, Windows 11 x64. This is an independent community modification, not a new Waku runtime.

[Français](README.fr.md)

## Installing

Use the complete **Celeste-Pack-1.0.0.zip** from the [release page](https://github.com/brg-2000/waku-ports/releases) once published. The SHA256 of the validated ZIP is:
`57C01EDD5B6553E05B5BBD99D6958AE915673C466A41E45CF093367F397CB835`.

Follow the [installation guide](distribution/README.md) inside the extracted ZIP. This Git branch is the corresponding source, not a ready-to-run installation: compiled helpers and the signed XPI are deliberately not committed here. Do not run its installer from this partial source tree. The release includes the exact tested native binaries, signed extension, sources, licenses and rollback support.

## Source locations

- [Celeste port](../celeste): 36 modified/added source files in their normal upstream locations.
- [Fullscreen detector source](../celeste/tools/fullscreen/CelesteFullscreen.cs) (GPL-3.0).
- [Wi-Fi helper](../celeste/tools/wifi) (original code MIT).
- [MediaBridge native host](distribution/native/native-host) and [extension](distribution/extension/source) (MIT).
- [Pack installer](distribution/Celeste-Pack.ps1), corresponding release documentation and integrity manifests, under [distribution](distribution).

The documentation, checksums and manifests under `distribution/` describe the complete ZIP; references to binary files and to `code/payload` are relative to that ZIP, not the partial source tree. The port source is not duplicated. Git attributes preserve release source bytes to avoid Windows newline conversion.

[Changes](distribution/CHANGELOG.md) · [Validation](distribution/VALIDATION.md) · [Build notes](distribution/BUILD.md) · [Licenses and attribution](distribution/THIRD-PARTY-NOTICES.md) · [Privacy](distribution/extension/PRIVACY.md)

Existing upstream attributions and licenses are preserved. Microsoft components in the standalone Wi-Fi executable retain their separate terms. The upstream Waku engine is not bundled.
