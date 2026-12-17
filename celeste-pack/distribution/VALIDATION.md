# Validation log / Journal de validation

Target: Waku MSIX 0.13.4.0, Windows 11 x64 build 26300, Celeste port commit
ab6a4970e87b80f33adb90730635ac0c210569e8. Tests reported by brg-2000 in December 2026.

- Isolated unified installer: check, install 44 files, rollback, restore existing files and registry,
  conflict refusal, selective JSON restoration, preservation of personal configuration.
- RC2 real installation: 44 operations, 42 backups, 2 new files. 19/19 functional checks passed.
  Real restoration: 9/9 functional checks passed; the prior registry path and previous Wi-Fi
  binary were subsequently recognized. Independent full restoration hash report was not supplied.
- RC3: all three read-only checks passed (implicit package path from same/different working
  directory, explicit package path).
- RC4: 12 license documents verified; missing SDK license refused, restored file validated;
  installation without explicit SDK acceptance refused. Check: 44 planned operations.
- Autonomous CelesteWifi verified SHA256 EA9D5754A3A1E8386FB7BC6F7A6CCB08C6E9FDD3FD878E0893901FC7AF751E4C.
  Microsoft.Windows.SDK.NET.dll (24,877,600 bytes at offset 73,510,912) and
  WinRT.Runtime.dll (528,944 bytes at offset 98,390,016) matched their SDK originals byte-for-byte.
- Signed XPI 1.0.0 accepted by Zen and persisted after a full restart; previously tested.
- Final assembly: installer changes versus RC4 limited to version banner and the license manifest
  hash after updating attribution and confirmed MIT choice.
- Final 1.0.0 (17 December 2026): read-only check verified the signed XPI, 12 license
  documents and 44 planned file operations. A real installation was performed; the user
  confirmed a journal status of Installed, 44 operations, and recorded explicit SDK acceptance
  with the expected SDK license SHA256.
- Final functional validation: 13/13 checks passed (startup, favorites and launcher, calendar
  and agenda, theme persistence, fullscreen and launcher, Wi-Fi, Settings, native host and
  album enrichment in both dashboard views, synchronized lyrics, responsiveness).
- Distribution privacy checks: 75 input files, no suspicious file names; account/path
  string audit of 75 files and the 12 entries of the signed XPI returned zero matches.
  This was a targeted check, not a guarantee of absence of all private data.
- Archive preparation updates only documentation, the release metadata and the SHA256
  inventory; the installer, functional payloads, native binaries, signed XPI and licenses
  are unchanged. The final archive is verified at assembly time. GitHub publication and
  testing outside the reference configuration are separate steps.

This is test evidence, not a claim of support for every Windows configuration or browser.
