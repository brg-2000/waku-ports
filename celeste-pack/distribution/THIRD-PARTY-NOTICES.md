# Celeste Pack — licences et crédits / licenses and credits

Copyright (c) 2026 brg-2000 — contributions originales uniquement / original contributions only.

Projet communautaire indépendant. Ni affiliation, ni approbation par Caelestia,
Waku, Microsoft, Deezer ou Mozilla ne sont revendiquées.

| Composant / Component | Licence / License |
|---|---|
| Port Celeste, adaptations du port, CelesteFullscreen, installateur PowerShell | GPL-3.0 — [LICENSE](licenses/celeste/LICENSE) |
| Code original CelesteWifi (programme indépendant / independent program) | [MIT](licenses/celeste-wifi/LICENSE) |
| Celeste Media Bridge, extension et host natif | [MIT](licenses/mediabridge/LICENSE) |
| Microsoft.NETCore.App.Runtime.win-x64 10.0.16 | [MIT](licenses/dotnet/LICENSE.TXT) ; [third-party notices](licenses/dotnet/THIRD-PARTY-NOTICES.TXT) |
| Microsoft.Windows.SDK.NET.Ref 10.0.19041.57 (Microsoft.Windows.SDK.NET.dll, WinRT.Runtime.dll) | [Microsoft Windows SDK terms](licenses/windows-sdk/sdk_license.rtf) ; [REDIST list copy](licenses/windows-sdk/REDIST-copie-2024-10-21.md) |

## Attribution et provenance / Attribution and provenance

- Waku engine: https://github.com/JanDeDobbeleer/waku (MIT; not bundled).
- Waku-ports / Celeste: https://github.com/JanDeDobbeleer/waku-ports,
  ab6a4970e87b80f33adb90730635ac0c210569e8.
- Caelestia shell: https://github.com/caelestia-dots/shell, b51fdb3, per
  [upstream NOTICE](licenses/celeste/NOTICE), preserved without changes.
- Original customizations: brg-2000, December 2026. See MODIFICATIONS.md.
- Microsoft packages: https://www.nuget.org/packages/Microsoft.NETCore.App.Runtime.win-x64/10.0.16
  and https://www.nuget.org/packages/Microsoft.Windows.SDK.NET.Ref/10.0.19041.57.
  .NET runtime copyright .NET Foundation and Contributors; keep its full notices.
- Windows SDK terms source: https://aka.ms/WinSDKLicenseURL ;
  REDIST source: https://go.microsoft.com/fwlink/?LinkId=524842 (copy dated 2024-10-21).

The Windows SDK components are not relicensed under MIT or GPL by inclusion.
Read their complete terms before redistributing or using the autonomous
CelesteWifi executable. The installer requires explicit acceptance of those
terms before installation; this acceptance does not apply additional
restrictions to the GPL-covered source code. No agreement is required to
check or restore the existing installation. Preserve these files with all
redistributions. The independent GPL and MIT source files remain available.

The signed XPI remains unchanged; its corresponding original source is
provided separately in extension/source. The Mozilla signature does not
constitute endorsement. See extension/PRIVACY.md for the privacy notice.

The original Windows SDK DLLs were found byte-for-byte in the tested autonomous CelesteWifi binary (SHA256 EA9D5754A3A1E8386FB7BC6F7A6CCB08C6E9FDD3FD878E0893901FC7AF751E4C). The SDK redistribution terms remain applicable; read them in full.
