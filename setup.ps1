# Downloads the verified victory.exe, checks its SHA-256, and checks the PC setup.
# Does not download the game. Run it in your main account:
#   powershell -NoProfile -ExecutionPolicy Bypass -File setup.ps1
$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'

$Expect = 'BD5C867370B3DE7B3A227F48EFFF3F51E5A1C12ECAD965AA1C6D5DC291C34B19'
$Url = 'https://github.com/eldavier888/VIctory-NVIDIA/releases/download/verified-e9151348/victory.exe'
$VcUrl = 'https://aka.ms/vs/17/release/vc_redist.x64.exe'
$VcHash = 'CC0FF0EB1DC3F5188AE6300FAEF32BF5BEEBA4BDD6E8E445A9184072096B713B'
$Dest = Join-Path ([Environment]::GetFolderPath('Desktop')) 'VIctory'
New-Item -ItemType Directory -Force $Dest | Out-Null

function Line($ok, $text) {
    $mark = if ($ok) { 'OK   ' } else { 'TODO ' }
    Write-Host "$mark $text"
}

Write-Host ''
Write-Host 'VIctory setup' -ForegroundColor Cyan
Write-Host "Folder: $Dest"
Write-Host ''

$exe = Join-Path $Dest 'victory.exe'
Write-Host 'Downloading the verified victory.exe...'
& curl.exe --location --fail --silent --show-error --output $exe $Url
if ($LASTEXITCODE -ne 0) { throw "download failed: $Url" }
$hash = (Get-FileHash $exe -Algorithm SHA256).Hash
if ($hash -ne $Expect) {
    Remove-Item $exe -Force
    throw "The download is not the verified file (got $hash). It was deleted."
}
Line $true "victory.exe hash matches."

$build = [Environment]::OSVersion.Version.Build
Line ($build -ge 22000) $(if ($build -ge 22000) { "Windows 11 (build $build)." } else { "Windows 10 (build $build). You also need the D3D12 file from the run guide." })

$gpu = Get-CimInstance Win32_VideoController | Select-Object -ExpandProperty Name
$nvidia = @($gpu | Where-Object { $_ -match 'NVIDIA' })
Line ($nvidia.Count -gt 0) ("GPU: " + ($gpu -join ', '))

$hags = (Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers' -Name HwSchMode -ErrorAction SilentlyContinue).HwSchMode
Line ($hags -eq 2) $(if ($hags -eq 2) { 'Hardware-accelerated GPU scheduling is on.' } else { 'Turn on Hardware-accelerated GPU scheduling: Settings, System, Display, Graphics. Then restart.' })

$vc = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\VisualStudio\14.0\VC\Runtimes\X64' -ErrorAction SilentlyContinue
if ($vc -and $vc.Installed -eq 1) {
    Line $true "Visual C++ x64 runtime is installed (version $($vc.Version))."
} else {
    Line $false 'Visual C++ x64 runtime is missing. Downloading Microsoft''s installer...'
    $redist = Join-Path $Dest 'VC_redist.x64.exe'
    & curl.exe --location --fail --silent --show-error --output $redist $VcUrl
    if ($LASTEXITCODE -ne 0) { throw "download failed: $VcUrl" }
    $sig = Get-AuthenticodeSignature $redist
    $who = if ($sig.SignerCertificate) { $sig.SignerCertificate.Subject } else { '' }
    if ($sig.Status -ne 'Valid' -or $who -notlike '*Microsoft Corporation*') {
        Remove-Item $redist -Force
        throw "VC++ installer is not signed by Microsoft ($($sig.Status) $who). It was deleted."
    }
    $got = (Get-FileHash $redist -Algorithm SHA256).Hash
    if ($got -eq $VcHash) {
        Line $true 'VC++ installer hash matches the copy checked on 2026-11-29.'
    } else {
        Line $true "VC++ installer is signed by Microsoft. Hash differs ($got); Microsoft updates this file."
    }
    Write-Host 'A Microsoft installer window will open. Click Install.'
    Start-Process $redist
}

Write-Host ''
Write-Host 'Next:' -ForegroundColor Cyan
Write-Host '1. Copy the victory.exe on your Desktop (folder VIctory) into the same folder as game_scarlett_master.exe.'
Write-Host '2. Play from a separate standard Windows account, with no saved logins.'
Write-Host '3. Double-click victory.exe. If Windows says unknown publisher: More info, Run anyway.'
Write-Host '4. When it asks to download NVIDIA''s DLSS files, press Enter.'
Write-Host '5. Full guide: https://github.com/eldavier888/gta6-port-check/blob/main/RUN_GUIDE.md'
Write-Host ''
