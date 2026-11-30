#!/usr/bin/env bash
# Runs on a GitHub-hosted Ubuntu runner only. Downloads the same files as analyze.ps1, checks
# hashes, and scans them with ClamAV (fresh signatures). Nothing downloaded is executed.
set -euo pipefail
work="$RUNNER_TEMP/verify"; out="$GITHUB_WORKSPACE/results"
mkdir -p "$work" "$out"

sudo apt-get update -qq
sudo apt-get install -y -qq clamav clamav-freshclam >/dev/null
sudo systemctl stop clamav-freshclam 2>/dev/null || true
sudo freshclam --quiet || sudo freshclam

get() { curl --location --fail --silent --show-error --proto '=https' --tlsv1.2 --output "$2" "$1"; }

get https://github.com/trustno1-coder/VIctory-NVIDIA/releases/download/v2026.11.29.05/victory.exe "$work/upstream-victory.exe"
get https://github.com/NVIDIA-RTX/Streamline/releases/download/v2.14.16/streamline-sdk-v2.14.16.zip "$work/streamline.zip"
get https://api.nuget.org/v3-flatcontainer/microsoft.direct3d.d3d12/1.614.1/microsoft.direct3d.d3d12.1.614.1.nupkg "$work/d3d12.nupkg"
get https://aka.ms/vs/17/release/vc_redist.x64.exe "$work/VC_redist.x64.exe"
cp "$GITHUB_WORKSPACE/our-build/victory.exe" "$work/our-victory.exe"

python3 -I - "$work" <<'PY'
import os, re, sys, zipfile
work = sys.argv[1]
want = {"sl.interposer.dll","sl.common.dll","sl.dlss.dll","sl.dlss_g.dll","sl.reflex.dll","sl.pcl.dll","nvngx_dlss.dll","nvngx_dlssg.dll"}
with zipfile.ZipFile(os.path.join(work, "streamline.zip")) as z:
    for i in z.infolist():
        b = os.path.basename(i.filename)
        if b in want and re.search(r"(^|/)bin/x64/[^/]+$", i.filename) and "/development/" not in i.filename:
            with z.open(i) as s, open(os.path.join(work, "streamline__" + b), "wb") as d:
                d.write(s.read())
with zipfile.ZipFile(os.path.join(work, "d3d12.nupkg")) as z:
    with z.open("build/native/bin/x64/D3D12Core.dll") as s, open(os.path.join(work, "d3d12__D3D12Core.dll"), "wb") as d:
        d.write(s.read())
PY

{
  echo "run: $GITHUB_SERVER_URL/$GITHUB_REPOSITORY/actions/runs/$GITHUB_RUN_ID"
  echo "clamav: $(clamscan --version)"
  echo
  echo "## sha256"
  (cd "$work" && sha256sum *)
  echo
  echo "## clamscan"
  clamscan --scan-archive=yes --max-filesize=600M --max-scansize=1200M "$work" || true
} > "$out/clamav.txt" 2>&1
cat "$out/clamav.txt"
rm -rf "$work"
