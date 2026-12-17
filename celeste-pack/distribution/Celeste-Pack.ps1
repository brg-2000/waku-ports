[CmdletBinding()]
param(
    [ValidateSet('Check','Install','Uninstall')]
    [string]$Action = 'Check',
    [string]$PackageRoot,
    [Parameter(Mandatory=$true)]
    [string]$CelesteRoot,
    [switch]$ApplyChanges,
    [switch]$AcceptWindowsSdkLicense
)

# CELESTE PACK 1.0.0 - REAL USER LOCATIONS.
# Check is read-only. Install/Uninstall require explicit -ApplyChanges.
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$Utf8 = [System.Text.UTF8Encoding]::new($false)
if (![Environment]::Is64BitProcess -or $env:PROCESSOR_ARCHITECTURE -ne 'AMD64') {
    throw 'Windows x64 and 64-bit PowerShell are required.'
}
$CelesteRoot = [IO.Path]::GetFullPath($CelesteRoot).TrimEnd('\')
# Resolve the default inside the script body, not in the parameter declaration.
if ([string]::IsNullOrWhiteSpace($PackageRoot)) {
    if ([string]::IsNullOrWhiteSpace($PSCommandPath)) {
        throw 'Cannot locate the installer script. Specify -PackageRoot explicitly.'
    }
    $PackageRoot = [IO.Path]::GetDirectoryName($PSCommandPath)
    if ([string]::IsNullOrWhiteSpace($PackageRoot)) {
        throw 'Cannot locate the package directory. Specify -PackageRoot explicitly.'
    }
}
$AssemblyRoot = [IO.Path]::GetFullPath($PackageRoot).TrimEnd('\')
$LocalData = [Environment]::GetFolderPath([Environment+SpecialFolder]::LocalApplicationData)
if (!$LocalData -or !(Test-Path -LiteralPath $LocalData -PathType Container)) {
    throw 'User LocalAppData is unavailable.'
}
$LocalData = [IO.Path]::GetFullPath($LocalData).TrimEnd('\')
$PackageRoot = Join-Path $AssemblyRoot 'native'
$BridgeRoot = Join-Path $LocalData 'CelesteMediaBridge'
$HostRoot = Join-Path $BridgeRoot 'host'
$JournalParent = Join-Path $LocalData 'CelestePack'
$JournalRoot = Join-Path $JournalParent 'restore'
$JournalPath = Join-Path $JournalRoot 'journal.json'
$LegacyNativeJournal = Join-Path $BridgeRoot 'pack-native-restore'
$HostManifest = Join-Path $HostRoot 'com.celeste.mediabridge.json'
$ConfigPath = Join-Path $CelesteRoot 'config\shell.json'

function Paths-Overlap([string]$A,[string]$B) {
    return ($A -eq $B -or $A.StartsWith($B+'\',[StringComparison]::OrdinalIgnoreCase) -or
        $B.StartsWith($A+'\',[StringComparison]::OrdinalIgnoreCase))
}
foreach ($protected in @($AssemblyRoot,$BridgeRoot,$JournalParent)) {
    if (Paths-Overlap $CelesteRoot $protected) {
        throw 'Celeste, package, native host and journal directories must not overlap.'
    }
}
foreach ($protected in @($BridgeRoot,$JournalParent)) {
    if (Paths-Overlap $AssemblyRoot $protected) { throw 'Package must be outside native host and journal directories.' }
}
function Assert-PlainPath([string]$Path) {
    $cursor = [IO.Path]::GetFullPath($Path)
    while ($cursor) {
        if (Test-Path -LiteralPath $cursor) {
            $item = Get-Item -LiteralPath $cursor -Force
            if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) {
                throw "Reparse point not supported: $cursor"
            }
        }
        $parent = Split-Path -Path $cursor -Parent
        if (!$parent -or $parent -eq $cursor) { break }
        $cursor = $parent
    }
}
Assert-PlainPath $LocalData
Assert-PlainPath $AssemblyRoot
Assert-PlainPath $BridgeRoot
Assert-PlainPath $CelesteRoot
Assert-PlainPath $HostRoot
Assert-PlainPath $PackageRoot
Assert-PlainPath $JournalParent
Assert-PlainPath $JournalRoot
Assert-PlainPath $ConfigPath
Assert-PlainPath $LegacyNativeJournal
foreach ($dir in @($BridgeRoot,$JournalParent)) {
    if ((Test-Path -LiteralPath $dir) -and !(Test-Path -LiteralPath $dir -PathType Container)) {
        throw "Expected application data directory: $dir"
    }
}
if (Test-Path -LiteralPath $LegacyNativeJournal) {
    throw 'A standalone native installer journal exists. Restore that installation before using the unified installer.'
}
if (!(Test-Path -LiteralPath (Join-Path $CelesteRoot 'shell.qml') -PathType Leaf)) {
    throw 'The selected Celeste distribution is missing shell.qml.'
}
if (Test-Path -LiteralPath (Join-Path (Split-Path $CelesteRoot -Parent) '.celeste-pack-test')) {
    throw 'Do not use the release installer on the isolated test distribution.'
}
# The release candidate is tested with the installed MSIX version 0.13.4.0.
# Do not block restoration after an engine update.
if ($Action -ne 'Uninstall') {
    $wakuPackages = @(Get-AppxPackage -Name 'JanDeDobbeleer.Waku')
    if ($wakuPackages.Count -ne 1 -or $wakuPackages[0].Version.ToString() -ne '0.13.4.0') {
        throw 'This release candidate requires the tested Waku MSIX version 0.13.4.0.'
    }
    Write-Host "Waku MSIX version: $($wakuPackages[0].Version)"
}

function Get-Sha([string]$Path) {
    (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash
}
function Get-BytesSha([byte[]]$Bytes) {
    $sha = [Security.Cryptography.SHA256]::Create()
    try { [BitConverter]::ToString($sha.ComputeHash($Bytes)).Replace('-','') }
    finally { $sha.Dispose() }
}
$TargetId = (Get-BytesSha ($Utf8.GetBytes($CelesteRoot.ToLowerInvariant()))).Substring(0,20)
$RegPath = 'Software\Mozilla\NativeMessagingHosts\com.celeste.mediabridge' 

function Read-Reg {
    $key = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey($RegPath)
    if ($null -eq $key) {
        return [pscustomobject]@{ KeyExists=$false; HasDefault=$false; Kind=''; Value='' }
    }
    try {
        $has = $key.GetValueNames() -contains ''
        if (!$has) {
            return [pscustomobject]@{ KeyExists=$true; HasDefault=$false; Kind=''; Value='' }
        }
        $kind = $key.GetValueKind('').ToString()
        if ($kind -notin @('String','ExpandString')) {
            throw 'Unexpected registry value type; no changes made.'
        }
        [pscustomobject]@{
            KeyExists=$true; HasDefault=$true; Kind=$kind
            Value=[string]$key.GetValue('', $null, [Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames)
        }
    } finally { $key.Dispose() }
}
function Set-RegDefault([string]$Value, [string]$Kind) {
    $key = [Microsoft.Win32.Registry]::CurrentUser.CreateSubKey($RegPath)
    try { $key.SetValue('', $Value, [Microsoft.Win32.RegistryValueKind]$Kind) }
    finally { $key.Dispose() }
}
function Restore-Reg($Snapshot) {
    if ($Snapshot.HasDefault) { Set-RegDefault $Snapshot.Value $Snapshot.Kind; return }
    $key = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey($RegPath,$true)
    if ($null -eq $key) { return }
    try {
        $key.DeleteValue('', $false)
        $empty = ($key.ValueCount -eq 0 -and $key.SubKeyCount -eq 0)
    } finally { $key.Dispose() }
    if (!$Snapshot.KeyExists -and $empty) {
        [Microsoft.Win32.Registry]::CurrentUser.DeleteSubKey($RegPath,$false)
    }
}
function Equal-Reg($A,$B) {
    ($A.KeyExists -eq $B.KeyExists -and
     $A.HasDefault -eq $B.HasDefault -and
     $A.Kind -eq $B.Kind -and $A.Value -ceq $B.Value)
}

function Write-Atomic([string]$Target, [string]$Source, [string]$Text, [bool]$Generated) {
    Assert-PlainPath $Target
    $parent = Split-Path $Target -Parent
    $temp = Join-Path $parent ('.celeste-native-' + [guid]::NewGuid().ToString('N') + '.tmp')
    try {
        if ($Generated) { [IO.File]::WriteAllText($temp,$Text,$Utf8) }
        else { [IO.File]::Copy($Source,$temp,$false) }
        if ([IO.File]::Exists($Target)) {
            $replaceBackup = $temp + '.backup'
            [IO.File]::Replace($temp,$Target,$replaceBackup)
            [IO.File]::Delete($replaceBackup)
        }
        else { [IO.File]::Move($temp,$Target) }
    } finally {
        if ([IO.File]::Exists($temp)) { [IO.File]::Delete($temp) }
    }
}
function Write-Journal($State) {
    $data = $State | ConvertTo-Json -Depth 12
    Write-Atomic $JournalPath '' $data $true
}
function Remove-EmptyDirs($Dirs) {
    foreach ($dir in @($Dirs | Sort-Object Length -Descending)) {
        Assert-PlainPath $dir
        if ((Test-Path -LiteralPath $dir -PathType Container) -and
            @(Get-ChildItem -LiteralPath $dir -Force).Count -eq 0) {
            [IO.Directory]::Delete($dir,$false)
        }
    }
}

# Exact allowlist for the seven packaged files; native host source is verified
# but deliberately remains in the source package, not the installed host directory.
$allowed = @(
    'payload\tools\fullscreen\CelesteFullscreen.exe',
    'payload\tools\fullscreen\CelesteFullscreen.cs',
    'payload\tools\wifi\CelesteWifi.exe',
    'payload\tools\wifi\CelesteWifi.csproj',
    'payload\tools\wifi\Program.cs',
    'native-host\CelesteMediaBridge.exe',
    'native-host\CelesteMediaBridge.cs'
)
$destinations = @{
    'payload\tools\fullscreen\CelesteFullscreen.exe' = (Join-Path $CelesteRoot 'tools\fullscreen\CelesteFullscreen.exe')
    'payload\tools\fullscreen\CelesteFullscreen.cs' = (Join-Path $CelesteRoot 'tools\fullscreen\CelesteFullscreen.cs')
    'payload\tools\wifi\CelesteWifi.exe' = (Join-Path $CelesteRoot 'tools\wifi\CelesteWifi.exe')
    'payload\tools\wifi\CelesteWifi.csproj' = (Join-Path $CelesteRoot 'tools\wifi\CelesteWifi.csproj')
    'payload\tools\wifi\Program.cs' = (Join-Path $CelesteRoot 'tools\wifi\Program.cs')
    'native-host\CelesteMediaBridge.exe' = (Join-Path $HostRoot 'CelesteMediaBridge.exe')
}
$nativeManifestText = ([ordered]@{
    name='com.celeste.mediabridge'; description='Celeste Media Bridge'
    path=(Join-Path $HostRoot 'CelesteMediaBridge.exe')
    type='stdio'; allowed_extensions=@('celeste-media-bridge@celeste.local')
} | ConvertTo-Json -Depth 5)

function Read-Package {
    $manifestPath = Join-Path $PackageRoot 'inventaire-natif.json'
    Assert-PlainPath $manifestPath
    if ((Get-Sha $manifestPath) -ne '7A20FA83772FB2337A27854B5D8872DD8F17AA414ADEDA30D492E78CFBEF55B0') {
        throw 'Native manifest differs from the verified release manifest.'
    }
    $manifest = Get-Content -LiteralPath $manifestPath -Raw -Encoding UTF8 | ConvertFrom-Json
    if ($manifest.SchemaVersion -ne 1 -or $manifest.VersionPack -ne '1.0.0' -or
        $manifest.ArchitectureCible -ne 'win-x64' -or $manifest.CelesteWifiAutonome -ne $true) {
        throw 'Package manifest incompatible.'
    }
    $entries = @($manifest.Fichiers)
    if ($entries.Count -ne $allowed.Count) { throw 'Unexpected number of package entries.' }
    $seen = @{}
    foreach ($entry in $entries) {
        $rel = [string]$entry.Chemin
        if ($allowed -cnotcontains $rel -or $seen.ContainsKey($rel)) {
            throw "Unexpected or duplicated package path: $rel"
        }
        $seen[$rel] = $true
        $file = Join-Path $PackageRoot $rel
        Assert-PlainPath $file
        if (!(Test-Path -LiteralPath $file -PathType Leaf)) { throw "Missing file: $rel" }
        if ($entry.SHA256 -notmatch '^[A-Fa-f0-9]{64}$' -or
            (Get-Item -LiteralPath $file).Length -ne $entry.TailleOctets -or
            (Get-Sha $file) -ne $entry.SHA256) { throw "Invalid package hash or size: $rel" }
        [pscustomobject]@{ Relative=$rel; Source=$file; Hash=([string]$entry.SHA256).ToUpperInvariant() }
    }
}
# The exact verified release inputs are pinned below.
$codeManifestPath = Join-Path $AssemblyRoot 'code\manifest-code.json'
$XpiPath = Join-Path $AssemblyRoot 'extension\Celeste-Media-Bridge-1.0.0.xpi'
Assert-PlainPath $codeManifestPath
Assert-PlainPath $XpiPath
if ((Get-Sha $codeManifestPath) -ne 'B20905E0F9EA4C607112313457FDA9D70C5019AD8FA6C06A1633D9FE8CF92C36') {
    throw 'Code manifest mismatch.'
}
if ((Get-Sha $XpiPath) -ne '6E3048E6CEB64660349F71E51C77714775C3FAACEEE66798FDE4A85CFDFE681E') {
    throw 'Signed XPI mismatch.'
}
$codeManifest = Get-Content -LiteralPath $codeManifestPath -Raw -Encoding UTF8 | ConvertFrom-Json
$codeFiles = @($codeManifest.files)
if ($codeManifest.schemaVersion -ne 1 -or $codeManifest.scope -ne 'code-only' -or
    $codeManifest.reference.commit -ne 'ab6a4970e87b80f33adb90730635ac0c210569e8' -or
    $codeFiles.Count -ne 36) { throw 'Unexpected code manifest.' }
$codeTargets = @{}
$codeHashes = @{}
foreach ($entry in $codeFiles) {
    $relative = [string]$entry.path
    if (($relative -ne 'shell.qml' -and $relative -notmatch '^modules/[A-Za-z0-9._/-]+$') -or
        $relative -match '(^|/)\.\.?(/|$)' -or $relative.Contains('//') -or
        $codeTargets.ContainsKey($relative)) { throw "Invalid code path: $relative" }
    $codeTargets[$relative] = Join-Path $CelesteRoot ($relative.Replace('/', '\'))
    $codeHashes[$codeTargets[$relative]] = [string]$entry.payloadSha256
}

function New-ConfigRecord {
    $cfg = [pscustomobject]@{}
    $before = ''
    if (Test-Path -LiteralPath $ConfigPath) {
        if (!(Test-Path -LiteralPath $ConfigPath -PathType Leaf)) { throw 'Configuration is not a file.' }
        $bytes = [IO.File]::ReadAllBytes($ConfigPath)
        $before = Get-BytesSha $bytes
        $cfg = Read-ConfigObject $bytes
        Assert-JsonDepth $cfg
    }
    $settings = @(
        @{ Group='general'; Name='showOverFullscreen' },
        @{ Group='bar'; Name='persistent' },
        @{ Group='bar'; Name='showOnHover' }
    )
    $changed = $false
    foreach ($s in $settings) {
        $sectionProp = $cfg.PSObject.Properties[$s.Group]
        if ($null -eq $sectionProp) {
            $cfg | Add-Member -NotePropertyName $s.Group -NotePropertyValue ([pscustomobject]@{})
            $sectionProp = $cfg.PSObject.Properties[$s.Group]
            $changed = $true
        }
        $section = $sectionProp.Value
        if ($section -isnot [pscustomobject]) { throw "Invalid configuration section: $($s.Group)" }
        $property = $section.PSObject.Properties[$s.Name]
        if ($null -eq $property) {
            $section | Add-Member -NotePropertyName $s.Name -NotePropertyValue $true
            $changed = $true
        } else {
            if ($property.Value -isnot [bool]) { throw "Invalid configuration value: $($s.Group).$($s.Name)" }
            if (!$property.Value) { $property.Value = $true; $changed = $true }
        }
    }
    if (!$changed -and $before) {
        $text = ''
        $hash = $before
        $generated = $false
        $source = $ConfigPath
    } else {
        $text = $cfg | ConvertTo-Json -Depth 100
        $hash = Get-BytesSha ($Utf8.GetBytes($text))
        $generated = $true
        $source = ''
    }
    [pscustomobject]@{
        Source=$source; Target=$ConfigPath; Hash=$hash; Generated=$generated
        Text=$text; Category='Config'; ExpectedBefore=$before
    }
}

function New-Plan($Package) {
    $originalCount = 0
    $newCount = 0
    $identicalCount = 0
    $codeRecords = @(foreach ($entry in $codeFiles) {
        $relative = [string]$entry.path
        $source = Join-Path (Join-Path $AssemblyRoot 'code\payload') ($relative.Replace('/', '\'))
        $target = $codeTargets[$relative]
        Assert-PlainPath $source
        Assert-PlainPath $target
        if (!(Test-Path -LiteralPath $source -PathType Leaf) -or
            (Get-Sha $source) -ne $entry.payloadSha256 -or
            (Get-Item -LiteralPath $source).Length -ne $entry.payloadSizeBytes) { throw "Code payload mismatch: $relative" }
        $exists = Test-Path -LiteralPath $target
        if ($exists -and !(Test-Path -LiteralPath $target -PathType Leaf)) { throw "Not a file: $target" }
        $actual = if ($exists) { Get-Sha $target } else { '' }
        if ($exists -and $actual -eq $entry.payloadSha256) { $identicalCount++ }
        elseif ($entry.operation -eq 'replace' -and $exists -and $actual -eq $entry.originalSha256) { $originalCount++ }
        elseif ($entry.operation -eq 'add' -and !$exists) { $newCount++ }
        else { throw "Code conflict: $target" }
        [pscustomobject]@{
            Source=$source; Target=$target; Hash=$entry.payloadSha256; Generated=$false; Text=''
            Category='Code'; ExpectedBefore=$actual
        }
    })
    if (!($identicalCount -eq 36 -or ($originalCount -eq 30 -and $newCount -eq 6))) {
        throw 'Mixed original/custom code state.'
    }
    if (@(Get-ChildItem -LiteralPath (Join-Path $AssemblyRoot 'code\payload') -Recurse -File -Force).Count -ne 36) {
        throw 'Unexpected code payload inventory.'
    }
    $records = @(
        $codeRecords
        foreach ($entry in $Package) {
            if ($destinations.ContainsKey($entry.Relative)) {
                [pscustomobject]@{
                    Source=$entry.Source; Target=$destinations[$entry.Relative]; Hash=$entry.Hash
                    Generated=$false; Text=''; Category='Native'; ExpectedBefore=$null
                }
            }
        }
        [pscustomobject]@{
            Source=''; Target=$HostManifest; Hash=(Get-BytesSha ($Utf8.GetBytes($nativeManifestText)))
            Generated=$true; Text=$nativeManifestText; Category='Native'; ExpectedBefore=$null
        }
        New-ConfigRecord
    )
    if ($records.Count -ne 44) { throw 'Unexpected transaction size.' }
    $i=0
    foreach ($record in $records) {
        Assert-PlainPath $record.Target
        $exists = Test-Path -LiteralPath $record.Target
        if ($exists -and !(Test-Path -LiteralPath $record.Target -PathType Leaf)) {
            throw "Target is not a file: $($record.Target)"
        }
        $originalHash = if ($exists) { Get-Sha $record.Target } else { '' }
        if ($null -ne $record.ExpectedBefore -and $originalHash -ne $record.ExpectedBefore) {
            throw "Target changed while planning: $($record.Target)"
        }
        [pscustomobject]@{
            Source=$record.Source; Target=$record.Target; Hash=$record.Hash
            Generated=$record.Generated; Text=$record.Text; Category=$record.Category
            Existed=[bool]$exists; OriginalHash=$originalHash; Backup=('file-{0:D2}' -f $i)
        }
        $i++
    }
}
# Selective restoration applies ONLY to shell.json. Physical backups and
# installed hashes remain mandatory for the other 43 managed files.
function Read-ConfigObject([byte[]]$Bytes) {
    $strictUtf8 = [System.Text.UTF8Encoding]::new($false,$true)
    $text = $strictUtf8.GetString($Bytes).TrimStart([char]0xFEFF)
    if (!$text.TrimStart().StartsWith('{')) { throw 'Configuration is not a JSON object; restoration refused.' }
    $cfg = $text | ConvertFrom-Json
    if ($cfg -isnot [pscustomobject]) { throw 'Configuration is not a JSON object; restoration refused.' }
    return $cfg
}
function Assert-JsonDepth($Value,[int]$Depth=0) {
    if ($Depth -gt 80) { throw 'Configuration nesting too deep; restoration refused.' }
    if ($Value -is [pscustomobject]) {
        foreach ($p in $Value.PSObject.Properties) {
            Assert-JsonDepth $p.Value ($Depth+1)
        }
    } elseif ($Value -is [System.Collections.IList]) {
        foreach ($child in $Value) { Assert-JsonDepth $child ($Depth+1) }
    }
}
function New-ConfigRestorePlan($State) {
    $op = @($State.Operations | Where-Object { $_.Target -eq $ConfigPath })
    if ($op.Count -ne 1) { throw 'Expected one configuration operation.' }
    $op = $op[0]
    Assert-PlainPath $ConfigPath
    $beforeExists = Test-Path -LiteralPath $ConfigPath
    if ($beforeExists -and !(Test-Path -LiteralPath $ConfigPath -PathType Leaf)) {
        throw 'Configuration path is not a file; restoration refused.'
    }
    $beforeBytes = $null
    $beforeHash = ''
    if ($beforeExists) {
        $beforeBytes = [IO.File]::ReadAllBytes($ConfigPath)
        $beforeHash = Get-BytesSha $beforeBytes
    }
    $result = [pscustomobject]@{
        Mode='KeepMissing'; BeforeExists=[bool]$beforeExists; BeforeHash=$beforeHash
        BeforeBytes=$beforeBytes; AfterExists=$false; AfterHash=''
        Text=''; OriginalBackup=''; Restored=0; Removed=0; Preserved=0
    }
    # The user removed the whole file: preserve that choice.
    if (!$beforeExists) { return $result }
    $result.AfterExists = $true
    $result.AfterHash = $beforeHash
    if ($beforeHash -eq $op.Hash) {
        # No later edits: exactly restore or remove the original file.
        if ($op.Existed) {
            $result.Mode='RestoreOriginal'
            $result.OriginalBackup=Join-Path $JournalRoot $op.Backup
            $result.AfterHash=$op.OriginalHash
            if ($beforeHash -eq $op.OriginalHash) { $result.Mode='Keep' }
        } else {
            $result.Mode='Remove'
            $result.AfterExists=$false
            $result.AfterHash=''
        }
        return $result
    }

    # The current file differs from the installed bytes. Validate both JSON
    # documents before writing anything, retain all unrelated current keys.
    $current = Read-ConfigObject $beforeBytes
    Assert-JsonDepth $current
    $original = [pscustomobject]@{}
    if ($op.Existed) {
        $original = Read-ConfigObject ([IO.File]::ReadAllBytes((Join-Path $JournalRoot $op.Backup)))
        Assert-JsonDepth $original
    }
    $settings = @(
        @{ Group='general'; Name='showOverFullscreen' },
        @{ Group='bar'; Name='persistent' },
        @{ Group='bar'; Name='showOnHover' }
    )
    $createdSectionsTouched = @{}
    foreach ($s in $settings) {
        $oldSection = $original.PSObject.Properties[$s.Group]
        $oldField = $null
        if ($null -ne $oldSection) {
            if ($oldSection.Value -isnot [pscustomobject]) { throw 'Original config section invalid; restoration refused.' }
            $oldField = $oldSection.Value.PSObject.Properties[$s.Name]
            if ($null -ne $oldField -and $oldField.Value -isnot [bool]) {
                throw 'Original config field invalid; restoration refused.'
            }
        }
        # The pack did not change a field that was already true.
        if ($null -ne $oldField -and $oldField.Value -eq $true) {
            $result.Preserved++
            continue
        }
        $nowSection = $current.PSObject.Properties[$s.Group]
        if ($null -eq $nowSection -or $nowSection.Value -isnot [pscustomobject]) {
            $result.Preserved++
            continue
        }
        $nowField = $nowSection.Value.PSObject.Properties[$s.Name]
        # Missing or explicitly changed fields are user edits.
        if ($null -eq $nowField -or $nowField.Value -isnot [bool] -or !$nowField.Value) {
            $result.Preserved++
            continue
        }
        if ($null -eq $oldField) {
            $nowSection.Value.PSObject.Properties.Remove($nowField.Name)
            $result.Removed++
            if ($null -eq $oldSection) { $createdSectionsTouched[$s.Group]=$true }
        } else {
            $nowField.Value = $oldField.Value
            $result.Restored++
        }
    }
    # Drop a section introduced by the pack only if it is now empty and
    # we actually removed a pack-owned field from that section.
    foreach ($name in $createdSectionsTouched.Keys) {
        $sectionProp = $current.PSObject.Properties[$name]
        if ($null -ne $sectionProp -and @($sectionProp.Value.PSObject.Properties).Count -eq 0) {
            $current.PSObject.Properties.Remove($sectionProp.Name)
        }
    }
    if ($result.Restored + $result.Removed -eq 0) {
        $result.Mode='Keep'
        return $result
    }
    $result.Mode='Merge'
    $result.Text=$current | ConvertTo-Json -Depth 100
    $result.AfterHash=Get-BytesSha ($Utf8.GetBytes($result.Text))
    return $result
}
function Apply-ConfigRestorePlan($Plan) {
    Assert-PlainPath $ConfigPath
    $exists = Test-Path -LiteralPath $ConfigPath
    if ($exists -ne $Plan.BeforeExists -or
        ($exists -and (!(Test-Path -LiteralPath $ConfigPath -PathType Leaf) -or
            (Get-Sha $ConfigPath) -ne $Plan.BeforeHash))) {
        throw 'Configuration changed during restoration preparation; no config write made.'
    }
    switch ($Plan.Mode) {
        'RestoreOriginal' { Write-Atomic $ConfigPath $Plan.OriginalBackup '' $false }
        'Remove' { [IO.File]::Delete($ConfigPath) }
        'Merge' { Write-Atomic $ConfigPath '' $Plan.Text $true }
        'Keep' {}
        'KeepMissing' {}
        default { throw 'Unknown config restoration mode.' }
    }
    Assert-ConfigResult $Plan
}
function Assert-ConfigResult($Plan) {
    if ($Plan.AfterExists) {
        if (!(Test-Path -LiteralPath $ConfigPath -PathType Leaf) -or (Get-Sha $ConfigPath) -ne $Plan.AfterHash) {
            throw 'Selective configuration restoration mismatch.'
        }
    } elseif (Test-Path -LiteralPath $ConfigPath) {
        throw 'Configuration should be absent after restoration.'
    }
}
function Assert-Backups($State) {
    $expectedNames = @('journal.json')
    if ($null -ne $State.ConfigRestore -and $State.ConfigRestore.BeforeExists) {
        $currentBackup = Join-Path $JournalRoot 'config-before-uninstall'
        Assert-PlainPath $currentBackup
        if (!(Test-Path -LiteralPath $currentBackup -PathType Leaf) -or
            (Get-Sha $currentBackup) -ne $State.ConfigRestore.BeforeHash) {
            throw 'Current config recovery backup missing or corrupt.'
        }
        $expectedNames += 'config-before-uninstall'
    }
    foreach ($op in @($State.Operations)) {
        Assert-PlainPath $op.Target
        if ($op.Existed) {
            $backup = Join-Path $JournalRoot $op.Backup
            Assert-PlainPath $backup
            if (!(Test-Path -LiteralPath $backup -PathType Leaf) -or
                (Get-Sha $backup) -ne $op.OriginalHash) { throw "Backup corrupt or missing: $backup" }
            $expectedNames += $op.Backup
        }
    }
    foreach ($entry in @(Get-ChildItem -LiteralPath $JournalRoot -Force)) {
        if ($entry.PSIsContainer -or $expectedNames -cnotcontains $entry.Name) {
            throw "Unexpected journal content; keep journal and request assistance: $($entry.Name)"
        }
    }
}
function Remove-Journal($State) {
    Assert-Backups $State
    foreach ($op in @($State.Operations)) {
        if ($op.Existed) { [IO.File]::Delete((Join-Path $JournalRoot $op.Backup)) }
    }
    if ($null -ne $State.ConfigRestore -and $State.ConfigRestore.BeforeExists) {
        [IO.File]::Delete((Join-Path $JournalRoot 'config-before-uninstall'))
    }
    [IO.File]::Delete($JournalPath)
    [IO.Directory]::Delete($JournalRoot,$false)
    if ($State.JournalParentCreated) {
        Remove-EmptyDirs @($JournalParent)
    }
}
function Restore-Files($State,$ConfigPlan=$null) {
    Assert-Backups $State
    if ($null -ne $ConfigPlan) { Apply-ConfigRestorePlan $ConfigPlan }
    foreach ($op in @($State.Operations)) {
        if ($null -ne $ConfigPlan -and $op.Target -eq $ConfigPath) { continue }
        if ($op.Existed) {
            Write-Atomic $op.Target (Join-Path $JournalRoot $op.Backup) '' $false
        } elseif (Test-Path -LiteralPath $op.Target -PathType Leaf) {
            [IO.File]::Delete($op.Target)
        }
    }
    Restore-Reg $State.Registry
    Remove-EmptyDirs $State.CreatedDirs
}
function Assert-Journal($State) {
    if ($State.SchemaVersion -ne 3 -or $State.TargetId -ne $TargetId -or
        $State.HostManifest -cne $HostManifest -or $State.RegistryPath -cne $RegPath) {
        throw 'Journal does not belong to the selected Celeste directory.'
    }
    $expected = @($destinations.Values) + @($HostManifest) + @($codeTargets.Values) + @($ConfigPath)
    $seen = @{}
    $backupNames = @{}
    if (@($State.Operations).Count -ne $expected.Count) { throw 'Unexpected journal operation count.' }
    foreach ($op in $State.Operations) {
        if ($expected -cnotcontains $op.Target -or $seen.ContainsKey($op.Target) -or
            $op.Backup -notmatch '^file-[0-9]{2}$' -or $backupNames.ContainsKey($op.Backup) -or $op.Hash -notmatch '^[A-F0-9]{64}$') {
            throw 'Unexpected journal operation.'
        }
        if ($codeHashes.ContainsKey($op.Target) -and $op.Hash -ne $codeHashes[$op.Target]) {
            throw 'Unexpected code hash in journal.'
        }
        $seen[$op.Target]=$true
        $backupNames[$op.Backup]=$true
        Assert-PlainPath $op.Target
    }
    $permittedDirs = @{}
    foreach ($target in $expected) {
        $dir = Split-Path $target -Parent
        while ($dir -ne $CelesteRoot -and $dir -ne $LocalData) {
            $permittedDirs[$dir]=$true
            $dir = Split-Path $dir -Parent
        }
    }
    foreach ($dir in @($State.CreatedDirs)) {
        if (!$permittedDirs.ContainsKey($dir) -or $dir -eq $CelesteRoot -or $dir -eq $LocalData) { throw 'Unexpected journal directory.' }
    }
}

Write-Host '=== CELESTE PACK 1.0.0: FINAL ASSEMBLY ==='
Write-Host "Action: $Action"
Write-Host "Package: $AssemblyRoot"
Write-Host "Celeste: $CelesteRoot"
Write-Host "Host: $HostRoot"
Write-Host "Journal: $JournalRoot"
Write-Host "Registry: HKCU:\$RegPath"

# Licensing is checked for installation and read-only checks, never for restoration.
$licenseCount = 0
if ($Action -ne 'Uninstall') {
    $licenseManifest = Join-Path $AssemblyRoot 'licenses\manifest-licenses.json'
    Assert-PlainPath $licenseManifest
    if (!(Test-Path -LiteralPath $licenseManifest -PathType Leaf) -or
        (Get-Sha $licenseManifest) -ne '69A9C8971F24DA198E5FBC64CF24A9C31E0620C841D814C7457C29FEEDDB3980') {
        throw 'Missing or changed license inventory; no changes made.'
    }
    $licenseData = Get-Content -LiteralPath $licenseManifest -Raw -Encoding UTF8 | ConvertFrom-Json
    if ($licenseData.schemaVersion -ne 1 -or @($licenseData.files).Count -ne 12) {
        throw 'Unexpected license inventory; no changes made.'
    }
    foreach ($entry in $licenseData.files) {
        $path = Join-Path $AssemblyRoot ($entry.path.Replace('/', '\'))
        Assert-PlainPath $path
        if (!(Test-Path -LiteralPath $path -PathType Leaf) -or (Get-Sha $path) -ne $entry.sha256) {
            throw "Missing or changed license document: $path"
        }
        $licenseCount++
    }
    Write-Host "License documents verified: $licenseCount"
    $sdkTermsPath = Join-Path $AssemblyRoot 'licenses\windows-sdk\sdk_license.rtf'
    Write-Host "Microsoft Windows SDK terms: $sdkTermsPath"
    if ($Action -eq 'Install' -and !$AcceptWindowsSdkLicense) {
        throw 'Read the Microsoft Windows SDK terms. Only if you accept those terms, rerun with -AcceptWindowsSdkLicense. No changes made.'
    }
    if ($Action -eq 'Install') {
        Write-Host 'Explicit acceptance provided for Microsoft Windows SDK terms only.'
    }
}

# Every real write requires explicit intent and closed apps.
if ($Action -ne 'Check') {
    if (!$ApplyChanges) { throw 'Real changes require the explicit -ApplyChanges switch.' }
    $running = @(Get-Process -Name 'waku','CelesteFullscreen','CelesteWifi','CelesteMediaBridge','zen','firefox' -ErrorAction SilentlyContinue)
    if ($running.Count -gt 0) {
        $names = ($running | Select-Object -ExpandProperty ProcessName -Unique) -join ', '
        throw "Close these applications before installing or uninstalling: $names"
    }
}
# One process per Windows user can install/restore the shared native host.
$mutex = $null
$mutexOwned = $false
try {
if ($Action -ne 'Check') {
    $sid = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value
    $mutex = [Threading.Mutex]::new($false,('Global\CelestePack-'+$sid))
    try {
        $mutexOwned = $mutex.WaitOne(0)
    } catch [Threading.AbandonedMutexException] {
        $mutexOwned = $true
        throw 'An earlier pack operation was interrupted. Inspect the journal before proceeding.'
    }
    if (!$mutexOwned) { throw 'Another pack installation or restoration is running.' }
}

if ($Action -eq 'Uninstall') {
    if (!(Test-Path -LiteralPath $JournalPath -PathType Leaf)) { throw 'Restoration journal missing.' }
    Assert-PlainPath $JournalPath
    $state = Get-Content -LiteralPath $JournalPath -Raw -Encoding UTF8 | ConvertFrom-Json
    Assert-Journal $state
    if ($state.Status -ne 'Installed') { throw 'Incomplete transaction; keep the journal and request assistance.' }
    # Keep the strict preflight for the other 43 files.
    if ($null -ne $state.ConfigRestore) { throw 'Unexpected previous restoration record.' }
    foreach ($op in $state.Operations) {
        if ($op.Target -eq $ConfigPath) { continue }
        if (!(Test-Path -LiteralPath $op.Target -PathType Leaf) -or (Get-Sha $op.Target) -ne $op.Hash) {
            throw "Installed file changed or missing; restoration refused: $($op.Target)"
        }
    }
    $expectedReg = [pscustomobject]@{ KeyExists=$true; HasDefault=$true; Kind='String'; Value=$HostManifest }
    if (!(Equal-Reg (Read-Reg) $expectedReg)) { throw 'Registry default changed; restoration refused.' }
    Assert-Backups $state
    # If the installer created the key, extra new values must not be removed.
    if (!$state.Registry.KeyExists) {
        $key = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey($RegPath)
        try {
            if ($key.ValueCount -ne 1 -or $key.SubKeyCount -ne 0) {
                throw 'Registry key has additional content; restoration refused.'
            }
        } finally { $key.Dispose() }
    }
    # Validate the current config before any destination change. Save its
    # exact bytes separately in the journal to support interrupted recovery.
    $configPlan = New-ConfigRestorePlan $state
    if ($configPlan.BeforeExists) {
        $cfgBackup = Join-Path $JournalRoot 'config-before-uninstall'
        if (Test-Path -LiteralPath $cfgBackup) { throw 'Existing current config recovery backup.' }
        [IO.File]::WriteAllBytes($cfgBackup,$configPlan.BeforeBytes)
        if ((Get-Sha $cfgBackup) -ne $configPlan.BeforeHash) { throw 'Current config recovery backup mismatch.' }
    }
    $state.ConfigRestore = $configPlan | Select-Object Mode,BeforeExists,BeforeHash,AfterExists,AfterHash,Restored,Removed,Preserved
    $state.Status='Restoring'
    Write-Journal $state
    Restore-Files $state $configPlan
    foreach ($op in $state.Operations) {
        if ($op.Target -eq $ConfigPath) { continue }
        if ($op.Existed) {
            if ((Get-Sha $op.Target) -ne $op.OriginalHash) { throw "Restoration mismatch: $($op.Target)" }
        } elseif (Test-Path -LiteralPath $op.Target) { throw "Residual file: $($op.Target)" }
    }
    Assert-ConfigResult $configPlan
    if (!(Equal-Reg (Read-Reg) $state.Registry)) { throw 'Registry restoration mismatch; journal retained.' }
    [pscustomobject]@{
        ConfigMode=$configPlan.Mode
        PackFieldsRestored=$configPlan.Restored
        PackFieldsRemoved=$configPlan.Removed
        FieldsLeftUnchanged=$configPlan.Preserved
        ConfigResultOK=$true
    } | Format-List
    Remove-Journal $state
    Write-Host 'UNINSTALL OK: 44 file operations and registry default restored.'
    exit 0
}

$package = @(Read-Package)
$plan = @(New-Plan $package)
$registry = Read-Reg
Write-Host "Native source files verified: $($package.Count)"
Write-Host "Planned file operations: $($plan.Count)"
$plan | Select-Object @{n='Destination';e={$_.Target}},
    @{n='Operation';e={if (!$_.Existed) {'New'} elseif ($_.OriginalHash -eq $_.Hash) {'Identical'} else {'Backup and replace'}}} |
    Format-Table -AutoSize -Wrap | Out-Host
Write-Host "Registry key exists: $($registry.KeyExists)"
Write-Host "Registry default exists: $($registry.HasDefault)"
if ($registry.HasDefault) { Write-Host "Previous manifest: $($registry.Value)" }
Write-Host "Journal exists: $(Test-Path -LiteralPath $JournalRoot)"
if (Test-Path -LiteralPath $JournalRoot) { throw 'Existing transaction journal; no changes made.' }
if ($Action -eq 'Check') {
    [pscustomobject]@{
        CodeFiles=@($plan | Where-Object Category -eq 'Code').Count
        NativeFiles=@($plan | Where-Object Category -eq 'Native').Count
        ConfigFiles=@($plan | Where-Object Category -eq 'Config').Count
        Operations=$plan.Count
        ExistingFiles=@($plan | Where-Object Existed).Count
        NewFiles=@($plan | Where-Object { !$_.Existed }).Count
        IdenticalFiles=@($plan | Where-Object { $_.Existed -and $_.OriginalHash -eq $_.Hash }).Count
        ReplaceFiles=@($plan | Where-Object { $_.Existed -and $_.OriginalHash -ne $_.Hash }).Count
        SignedXpiHashOK=$true
        LicenseFilesVerified=$licenseCount
        CheckOK=$true
    } | Format-List
    Write-Host 'CHECK OK: 44 file operations planned, XPI and real registry checked. No changes made.'
    exit 0
}

# Precompute and journal directory creation.
$dirs = @{}
foreach ($op in $plan) {
    $dir = Split-Path $op.Target -Parent
    while (!(Test-Path -LiteralPath $dir) -and $dir -ne $CelesteRoot -and $dir -ne $LocalData) {
        $dirs[$dir]=$true
        $dir = Split-Path $dir -Parent
    }
    if (!(Test-Path -LiteralPath $dir -PathType Container)) { throw "Target ancestor is not a directory: $dir" }
}
$createdDirs = @($dirs.Keys | Sort-Object Length)
$journalParentCreated = !(Test-Path -LiteralPath $JournalParent)
if ($journalParentCreated) {
    New-Item -ItemType Directory -Path $JournalParent | Out-Null
}
New-Item -ItemType Directory -Path $JournalRoot | Out-Null
$state = [pscustomobject]@{
    SchemaVersion=3; TargetId=$TargetId; HostManifest=$HostManifest; RegistryPath=$RegPath
    ConfigRestore=$null; JournalParentCreated=[bool]$journalParentCreated
    WindowsSdkLicenseAccepted=$true; WindowsSdkLicenseSha256='DD07EB178E00C6BBA4148457FC00FF77CD4887EB521D504186FE59C9EC8BBE62'
    Status='Prepared'; Registry=$registry; Operations=@($plan | Select-Object Target,Hash,Category,Existed,OriginalHash,Backup); CreatedDirs=$createdDirs
}
# Backups and complete journal are prepared before changing destination files.
try {
    foreach ($op in $plan) {
        if ($op.Existed) {
            $backup = Join-Path $JournalRoot $op.Backup
            [IO.File]::Copy($op.Target,$backup,$false)
            if ((Get-Sha $backup) -ne $op.OriginalHash) { throw "Backup mismatch: $backup" }
        }
    }
    Write-Journal $state
} catch {
    Write-Warning 'No destination changes made. Keep the staging journal for inspection.'
    throw
}
try {
    if (!(Equal-Reg (Read-Reg) $state.Registry)) { throw 'Registry changed while preparing installation.' }
    foreach ($op in $plan) {
        if ($op.Existed) {
            if (!(Test-Path -LiteralPath $op.Target -PathType Leaf) -or (Get-Sha $op.Target) -ne $op.OriginalHash) {
                throw "Destination modified while preparing installation: $($op.Target)"
            }
        } elseif (Test-Path -LiteralPath $op.Target) { throw "Destination appeared while preparing installation: $($op.Target)" }
    }
} catch {
    Write-Warning 'No destination changes made. Keep the staging journal for inspection.'
    throw
}
try {
    foreach ($dir in $createdDirs) {
        Assert-PlainPath $dir
        New-Item -ItemType Directory -Path $dir | Out-Null
    }
    foreach ($op in $plan) {
        if (!$op.Existed -or $op.OriginalHash -ne $op.Hash) {
            Write-Atomic $op.Target $op.Source $op.Text $op.Generated
        }
        if ((Get-Sha $op.Target) -ne $op.Hash) { throw "Installed hash mismatch: $($op.Target)" }
    }
    Set-RegDefault $HostManifest 'String'
    $expectedReg = [pscustomobject]@{ KeyExists=$true; HasDefault=$true; Kind='String'; Value=$HostManifest }
    if (!(Equal-Reg (Read-Reg) $expectedReg)) { throw 'Registry write failed.' }
    $state.Status='Installed'
    Write-Journal $state
    Write-Host 'INSTALL OK: 44 file operations and registry default verified.'
    [pscustomobject]@{
        CodeFiles=36; NativeFiles=7; ConfigFiles=1; Registry=1
        Operations=@($plan).Count
        Backups=@($plan | Where-Object Existed).Count
        NewFiles=@($plan | Where-Object { !$_.Existed }).Count
        Status=$state.Status
    } | Format-List
} catch {
    $failure=$_
    Write-Warning 'Installation failed; attempting rollback.'
    try {
        Restore-Files $state
        foreach ($op in $state.Operations) {
            if ($op.Existed) {
                if ((Get-Sha $op.Target) -ne $op.OriginalHash) { throw "Rollback mismatch: $($op.Target)" }
            } elseif (Test-Path -LiteralPath $op.Target) { throw "Residual file: $($op.Target)" }
        }
        if (!(Equal-Reg (Read-Reg) $state.Registry)) { throw 'Registry rollback mismatch.' }
        Remove-Journal $state
        Write-Warning 'Rollback completed.'
    } catch { Write-Warning "Rollback incomplete. Journal retained: $JournalRoot. $_" }
    throw $failure
}
} finally {
    if ($null -ne $mutex) {
        if ($mutexOwned) { $mutex.ReleaseMutex() }
        $mutex.Dispose()
    }
}
