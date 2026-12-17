# Build notes / Notes de compilation

Source distributions and tested release binaries are separate. A local rebuild is not guaranteed
to be byte-identical (compiler timestamps, SDK servicing and options); the release installer pins
the original validated binaries. Do not silently substitute rebuilt binary hashes. Revalidate,
regenerate the inventory and create a new release if you rebuild.

Les sources et les exécutables validés sont distincts. Les commandes ci-dessous donnent une
recette de reconstruction ; elles ne garantissent pas l'obtention d'empreintes identiques.
Toute reconstruction nécessite une nouvelle validation et un inventaire adapté.

## Source layout / Organisation

- `code/payload/`: complete source of the 36 changed/added QML/JavaScript/module files;
  use the upstream tree identified in the README for unchanged port files and tools.
- `native/payload/tools/fullscreen/CelesteFullscreen.cs`
- `native/payload/tools/wifi/CelesteWifi.csproj` and `Program.cs`
- `native/native-host/CelesteMediaBridge.cs`
- `extension/source/`: original add-on sources (MIT); source manifest JSON may have different
  formatting in Mozilla's signed XPI; the parsed manifest and six code files were verified.
- `Celeste-Pack.ps1`: installer and restoration source.

## Native rebuild recipe (Windows x64)

Run from the pack root, in Windows PowerShell; build into a **separate, new** directory
instead of replacing the pinned release payload. Keep stdout enabled for the helpers.

```powershell
$pack = (Get-Location).Path
$out = Join-Path $env:TEMP ("celeste-build-" + [guid]::NewGuid().ToString("N"))
New-Item -ItemType Directory -Path $out | Out-Null
$framework = "$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319"
$csc = "$framework\csc.exe"
& $csc /nologo /target:exe /platform:x64 /optimize+ "/out:$out\CelesteFullscreen.exe" "$pack\native\payload\tools\fullscreen\CelesteFullscreen.cs"
if ($LASTEXITCODE -ne 0) { throw "Fullscreen compilation failed." }
& $csc /nologo /target:exe /platform:x64 /optimize+ "/out:$out\CelesteMediaBridge.exe" "/reference:$framework\System.Web.Extensions.dll" "$pack\native\native-host\CelesteMediaBridge.cs"
if ($LASTEXITCODE -ne 0) { throw "MediaBridge compilation failed." }
```

Use .NET SDK 10.0.405 for CelesteWifi, Windows x64, target net10.0-windows10.0.19041.0.
The verified release used runtime 10.0.16 and Windows SDK package 10.0.19041.57.
Microsoft's terms apply to these dependencies. Read them before building/distributing.

```powershell
$project = "$pack\native\payload\tools\wifi\CelesteWifi.csproj"
$wifiSource = Join-Path $out "wifi-source"
New-Item -ItemType Directory -Path $wifiSource | Out-Null
Copy-Item -LiteralPath $project -Destination $wifiSource
Copy-Item -LiteralPath "$pack\native\payload\tools\wifi\Program.cs" -Destination $wifiSource
dotnet --version
dotnet publish "$wifiSource\CelesteWifi.csproj" -c Release -r win-x64 --self-contained true -o "$out\wifi-publish" -p:PublishSingleFile=true -p:IncludeNativeLibrariesForSelfExtract=true -p:PublishTrimmed=false -p:PublishReadyToRun=false -p:EnableCompressionInSingleFile=false -p:DebugType=None -p:RuntimeFrameworkVersion=10.0.16 -p:WindowsSdkPackageVersion=10.0.19041.57 -p:RestoreSources=https://api.nuget.org/v3/index.json
if ($LASTEXITCODE -ne 0) { throw "Wi-Fi compilation failed." }
& "$out\wifi-publish\CelesteWifi.exe" status
```

Confirm project.assets.json and the generated deps manifest; verify unmodified SDK DLLs and
the redistributability conditions before publishing any new executable. Source paths and flags
are a rebuild recipe based on the validated project and dependencies, not a claim that the
exact original build invocation or resulting hashes have been reproduced here.

Docs: https://learn.microsoft.com/dotnet/core/deploying/single-file ;
https://learn.microsoft.com/dotnet/core/compatibility/sdk/5.0/override-windows-sdk-package-version .

## Extension / Extension navigateur

The release contains the existing Mozilla-signed XPI. Source files can be reviewed or packaged
from extension/source. A modified archive must be submitted and signed again by Mozilla;
do not modify or rezip the signed XPI. See https://extensionworkshop.com/documentation/publish/
and the privacy notice.

## Publication

Preserve upstream history and notices in the waku-ports fork; never copy GPL Celeste code into
the MIT Waku engine repo. Keep compiled binaries as release artifacts rather than versioning
large binaries in source commits. Publish the exact corresponding source with the release.
No personal profile, agendas, shell.json, media files, logs, native host registration or
restoration journal in public packages.
