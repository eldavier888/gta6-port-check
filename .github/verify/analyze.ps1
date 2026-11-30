# Runs on a GitHub-hosted Windows runner only. Downloads the upstream release exe and the
# runtime dependency files, checks hashes, signatures and imports, extracts URLs, scans with
# Microsoft Defender, and writes text results. Nothing downloaded is ever executed.
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
$work = Join-Path $env:RUNNER_TEMP 'verify'
$out = Join-Path $env:GITHUB_WORKSPACE 'results'
New-Item -ItemType Directory -Force $work, $out | Out-Null

$UPSTREAM_URL = 'https://github.com/trustno1-coder/VIctory-NVIDIA/releases/download/v2026.11.29.05/victory.exe'
$UPSTREAM_SHA = '80612B22A3CB76503A361CAF241AFD54D110C64FFC2A6E0EFD9B7EDB30415A3F'
$SL_TAG = 'v2.14.16'
$SL_URL = "https://github.com/NVIDIA-RTX/Streamline/releases/download/$SL_TAG/streamline-sdk-$SL_TAG.zip"
$SL_SHA = '32041E51DB0CAB709A271B72A352281B690C2ABBD669A827809401A5DD23956B'
$SL_DLLS = 'sl.interposer.dll', 'sl.common.dll', 'sl.dlss.dll', 'sl.dlss_g.dll', 'sl.reflex.dll', 'sl.pcl.dll', 'nvngx_dlss.dll', 'nvngx_dlssg.dll'
$D3D_VER = '1.614.1'
$D3D_URL = "https://api.nuget.org/v3-flatcontainer/microsoft.direct3d.d3d12/$D3D_VER/microsoft.direct3d.d3d12.$D3D_VER.nupkg"
$D3D_PKG_SHA = '9880AA91602DD51DD6CF7911A2BCA7A2323513B15338573CDE014B3356EEAFF2'
$D3D_DLL_SHA = '8A23D826B25B4329522FF451CB52B7F2B34D7F2913CFEB878371CE8BD765FE2D'
$VC_URL = 'https://aka.ms/vs/17/release/vc_redist.x64.exe'

function Fetch([string]$Url, [string]$To) {
    New-Item -ItemType Directory -Force (Split-Path $To) | Out-Null
    & curl.exe --location --fail --silent --show-error --output $To $Url
    if ($LASTEXITCODE -ne 0) { throw "download failed: $Url" }
}
function Sha([string]$Path) { (Get-FileHash $Path -Algorithm SHA256).Hash }

$items = [System.Collections.Generic.List[object]]::new()
function Add-Item($Group, $Name, $Path, $Url, $Version, $Expected) {
    $items.Add([ordered]@{ group = $Group; name = $Name; path = $Path; url = $Url; version = $Version; expectedSha256 = $Expected })
}

# Upstream release exe (Step 4) and our own build (downloaded by the workflow as an artifact).
$up = Join-Path $work 'upstream\victory.exe'
Fetch $UPSTREAM_URL $up
Add-Item 'upstream-release' 'victory.exe' $up $UPSTREAM_URL 'v2026.11.29.05' $UPSTREAM_SHA
$ours = Join-Path $env:GITHUB_WORKSPACE 'our-build\victory.exe'
Add-Item 'our-build' 'victory.exe' $ours 'eldavier888/VIctory-NVIDIA@e9151348 (rebuilt in this run)' $null $null

# NVIDIA Streamline / DLSS: the zip, then the eight DLLs victory.exe loads, from bin\x64 (release, not development).
$slZip = Join-Path $work "streamline\streamline-sdk-$SL_TAG.zip"
Fetch $SL_URL $slZip
$slZipSha = Sha $slZip
$slDir = Join-Path $work 'streamline\unpacked'
Expand-Archive $slZip $slDir -Force
foreach ($n in $SL_DLLS) {
    $f = Get-ChildItem $slDir -Recurse -Filter $n |
        Where-Object { $_.FullName -match '\\bin\\x64\\' -and $_.FullName -notmatch '\\development\\' } | Select-Object -First 1
    if ($f) { Add-Item 'nvidia-streamline' $n $f.FullName "$SL_URL (inside, bin/x64)" $SL_TAG $null }
    else { Add-Item 'nvidia-streamline' $n $null "$SL_URL (inside, bin/x64)" $SL_TAG $null }
}

# D3D12 Agility SDK (Windows 10 only): the nupkg, then D3D12Core.dll from it.
$nupkg = Join-Path $work "d3d12\microsoft.direct3d.d3d12.$D3D_VER.nupkg"
Fetch $D3D_URL $nupkg
$d3dPkgSha = Sha $nupkg
Add-Type -AssemblyName System.IO.Compression.FileSystem
$zip = [IO.Compression.ZipFile]::OpenRead($nupkg)
try {
    $entry = $zip.Entries | Where-Object FullName -eq 'build/native/bin/x64/D3D12Core.dll'
    $d3dDll = Join-Path $work 'd3d12\D3D12Core.dll'
    [IO.Compression.ZipFileExtensions]::ExtractToFile($entry, $d3dDll, $true)
} finally { $zip.Dispose() }
Add-Item 'd3d12-agility-sdk' 'D3D12Core.dll' $d3dDll "$D3D_URL (build/native/bin/x64)" $D3D_VER $D3D_DLL_SHA

# Microsoft Visual C++ 2015-2022 x64 redistributable, from the official aka.ms link.
$vcFinal = (& curl.exe --location --silent --head --output NUL --write-out '%{url_effective}' $VC_URL).Trim()
$vc = Join-Path $work 'vcredist\VC_redist.x64.exe'
Fetch $VC_URL $vc
Add-Item 'vc-redist' 'VC_redist.x64.exe' $vc "$VC_URL -> $vcFinal" $null $null

# dumpbin from the runner's Visual Studio.
$vswhere = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio\Installer\vswhere.exe'
$dumpbin = & $vswhere -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -find 'VC\Tools\MSVC\**\bin\Hostx64\x64\dumpbin.exe' | Select-Object -First 1

function Get-Imports([string]$Path, [string]$Tag) {
    $text = & $dumpbin /nologo /imports $Path
    $text | Set-Content (Join-Path $out "imports-$Tag.txt") -Encoding utf8
    $dlls = @(); $delay = $false; $delayDlls = @()
    foreach ($line in $text) {
        if ($line -match 'Section contains the following delay load imports') { $delay = $true; continue }
        if ($line -match '^\s{4}([A-Za-z0-9_.\-]+\.dll)\s*$') { if ($delay) { $delayDlls += $Matches[1] } else { $dlls += $Matches[1] } }
    }
    [ordered]@{ dlls = @($dlls | ForEach-Object { $_.ToLowerInvariant() } | Sort-Object -Unique); delayLoad = @($delayDlls | ForEach-Object { $_.ToLowerInvariant() } | Sort-Object -Unique) }
}

function Get-Urls([string]$Path) {
    $bytes = [IO.File]::ReadAllBytes($Path)
    $texts = [Text.Encoding]::Latin1.GetString($bytes), [Text.Encoding]::Unicode.GetString($bytes)
    $urls = foreach ($t in $texts) { [regex]::Matches($t, 'https?://[A-Za-z0-9\-._~:/?#\[\]@!$&''()*+,;=%]{3,200}') | ForEach-Object Value }
    $urls = @($urls | Sort-Object -Unique)
    $hosts = @($urls | ForEach-Object { try { ([Uri]$_).Host.ToLowerInvariant() } catch { } } | Where-Object { $_ } | Sort-Object -Unique)
    [ordered]@{ urls = $urls; hosts = $hosts }
}

$results = foreach ($it in $items) {
    $r = [ordered]@{ group = $it.group; name = $it.name; url = $it.url; version = $it.version }
    if (-not $it.path -or -not (Test-Path $it.path)) { $r.status = 'MISSING'; $r; continue }
    $p = $it.path
    $r.sha256 = Sha $p
    $r.size = (Get-Item $p).Length
    if ($it.expectedSha256) { $r.expectedSha256 = $it.expectedSha256; $r.hashMatches = ($r.sha256 -eq $it.expectedSha256) }
    $vi = (Get-Item $p).VersionInfo
    $r.fileVersion = $vi.FileVersion; $r.productVersion = $vi.ProductVersion; $r.company = $vi.CompanyName
    $sig = Get-AuthenticodeSignature $p
    $r.signatureStatus = [string]$sig.Status
    $r.signer = if ($sig.SignerCertificate) { $sig.SignerCertificate.Subject } else { $null }
    $r.signerIssuer = if ($sig.SignerCertificate) { $sig.SignerCertificate.Issuer } else { $null }
    $r.timestamper = if ($sig.TimeStamperCertificate) { $sig.TimeStamperCertificate.Subject } else { $null }
    if ($it.name -eq 'victory.exe') {
        $tag = $it.group
        $r.imports = Get-Imports $p $tag
        $u = Get-Urls $p
        $r.urls = $u.urls; $r.hosts = $u.hosts
    }
    $r
}

# Upstream vs our build.
$upR = $results | Where-Object { $_.group -eq 'upstream-release' }
$ourR = $results | Where-Object { $_.group -eq 'our-build' }
$compare = [ordered]@{
    importsOnlyInUpstream = @($upR.imports.dlls | Where-Object { $_ -notin $ourR.imports.dlls })
    importsOnlyInOurs = @($ourR.imports.dlls | Where-Object { $_ -notin $upR.imports.dlls })
    delayLoadUpstream = $upR.imports.delayLoad; delayLoadOurs = $ourR.imports.delayLoad
    hostsOnlyInUpstream = @($upR.hosts | Where-Object { $_ -notin $ourR.hosts })
    hostsOnlyInOurs = @($ourR.hosts | Where-Object { $_ -notin $upR.hosts })
    urlsOnlyInUpstream = @($upR.urls | Where-Object { $_ -notin $ourR.urls })
    urlsOnlyInOurs = @($ourR.urls | Where-Object { $_ -notin $upR.urls })
}

# Microsoft Defender: update signatures, scan everything downloaded plus our build, no remediation.
$mp = Join-Path $env:ProgramFiles 'Windows Defender\MpCmdRun.exe'
$defender = [ordered]@{}
try {
    $upd = & $mp -SignatureUpdate 2>&1 | Out-String
    $defender.update = $upd.Trim()
    $scanDir = Join-Path $work 'scan'
    New-Item -ItemType Directory -Force $scanDir | Out-Null
    foreach ($it in $items) { if ($it.path -and (Test-Path $it.path)) { Copy-Item $it.path (Join-Path $scanDir ("{0}__{1}" -f $it.group, $it.name)) } }
    Copy-Item $slZip, $nupkg $scanDir
    $scan = & $mp -Scan -ScanType 3 -File $scanDir -DisableRemediation 2>&1 | Out-String
    $defender.exitCode = $LASTEXITCODE
    $defender.output = $scan.Trim()
    try { $st = Get-MpComputerStatus; $defender.engine = $st.AMEngineVersion; $defender.signatures = $st.AntivirusSignatureVersion } catch { $defender.status = "Get-MpComputerStatus failed: $($_.Exception.Message)" }
    $defender.threats = @(Get-MpThreatDetection -ErrorAction SilentlyContinue | ForEach-Object { "$($_.ThreatID): $($_.Resources -join ';')" })
} catch { $defender.error = $_.Exception.Message }

$summary = [ordered]@{
    run = "$env:GITHUB_SERVER_URL/$env:GITHUB_REPOSITORY/actions/runs/$env:GITHUB_RUN_ID"
    runner = "$env:ImageOS $env:ImageVersion"
    streamlineZip = [ordered]@{ url = $SL_URL; sha256 = $slZipSha; expected = $SL_SHA; matches = ($slZipSha -eq $SL_SHA) }
    d3d12Package = [ordered]@{ url = $D3D_URL; sha256 = $d3dPkgSha; expected = $D3D_PKG_SHA; matches = ($d3dPkgSha -eq $D3D_PKG_SHA) }
    files = @($results)
    compare = $compare
    defender = $defender
}
$summary | ConvertTo-Json -Depth 8 | Set-Content (Join-Path $out 'windows.json') -Encoding utf8
Write-Host ($summary | ConvertTo-Json -Depth 3)

# Delete every downloaded file; only text results leave this job.
Remove-Item $work -Recurse -Force -ErrorAction SilentlyContinue
