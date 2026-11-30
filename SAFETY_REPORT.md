# Safety report: GTA VI on PC via VIctory-NVIDIA

Date: 2026-11-29 (America/Toronto). Author: Cursor agent (Claude Opus 5.5), static review only.
Nothing was run on David's PC except reading files, git, the GitHub CLI and a Windows Defender scan.
`victory.exe` and the game were never run.

## Summary

| Item | Verdict | One-line reason |
| --- | --- | --- |
| Skidrow release / `AmericasLauncher.exe` | **DON'T RUN (Unverified)** | Not in any open-source repo, unsigned, can install other software. Not analysed, because no copy was provided. |
| Fork source, commit `41adb55167fa778fcaa5dc36fa18a1fa8dacd657` | **Clean** | No malicious code. There are real design weaknesses, listed below, but nothing hidden or hostile. |
| Upstream prebuilt `victory.exe` (v2026.11.29.05) | **Not checked** | Left for a sandboxed agent. Metadata only. |
| Our GitHub Actions build | **Built** | SHA-256 `BD5C867370B3DE7B3A227F48EFFF3F51E5A1C12ECAD965AA1C6D5DC291C34B19`. Static check clean, Defender clean. |
| Dependencies (NVIDIA DLSS/Streamline, VC++ runtime) | **Unverified** | Official sources and vendor hashes recorded; not downloaded or scanned here. |
| Game exe (`game_scarlett_master.exe`) | **No copy analysed** | **High risk if not genuine.** It runs as native code with your rights. |

## 1. Skidrow release and AmericasLauncher.exe: DON'T RUN

- "Grand Theft Auto VI v1.0.2.1 Recomp-P2P" (skidrowreloaded.com), about 208 GB. Installing it means running
  `AmericasLauncher.exe`, pointing it at `game_scarlett_master.exe` and clicking Build, and it may install winget.
- `AmericasLauncher.exe` appears nowhere in the open-source project. The only launcher in the repo is
  `victory.exe` itself plus `.cmd`/`.ps1` files you can read.
- GTA VI is officially PS5 and Xbox Series only. Fake GTA 6 PC downloads have delivered infostealers, RATs and
  ransomware (see the sources on the [live site](https://eldavier888.github.io/gta6-port-check/)).
- **Not verified:** no copy of the launcher was uploaded, so no hashes, imports, strings or scan results exist for it.
  It stays DON'T RUN no matter what, because nothing about the open-source project needs it.

## 2. Fork source: Clean (commit 41adb551)

- Repo: [eldavier888/VIctory-NVIDIA](https://github.com/eldavier888/VIctory-NVIDIA), forked from
  trustno1-coder/VIctory-NVIDIA.
- At audit time the fork was **identical to upstream** (0 commits ahead, 0 behind) at `41adb551`. Upstream has
  added commits since; the fork was **not** synced. The only change made to the fork is
  `.github/workflows/build-windows.yml` (commit `e9151348`).

### What was read in full

All 4 `build.rs`, `xtask/` (3 files), `.cargo/config.toml`, `.githooks/pre-commit`, all 26 files in `scripts/` and
`tools/`, all 7 root `.cmd` files, all 5 workflows in `.github/workflows/`. The Rust crates were searched for network,
process, DLL-loading and guest-execution code, and the relevant parts were read.

### Build-time code (runs when compiling)

- `apps/victory/build.rs`: linker flags only (exports `D3D12SDKVersion`/`D3D12SDKPath`, delay-loads `d3d12.dll`).
- `crates/victory-gpu/build.rs`: hashes source files with BLAKE3 and runs local `git describe`/`git rev-parse`
  (lines 48-72) for a version name. No network.
- `crates/victory-shader/build.rs`: hashes its own `src` files (FNV) and lists `VICTORY_*` names. No network, no writes.
- `tests/fixtures/hle-probe/build.rs`: linker flags only.
- `xtask` enforces a "no binaries in the repo" policy (`xtask/src/policy.rs`) and can set `core.hooksPath`.
  The one allowed binary is `crates/victory-formats/src/bcpack-tables.bin` (77,982 bytes, SHA-256
  `1F1D4760419202BB5672F0C428CE51E456B5D08FBAEC8F371D043FD94E01C36B`), a data table exempted at
  `xtask/src/policy.rs` lines 34-37. It starts with zeros and small integers, not an executable header.

### Scripts and workflows

No script or workflow does any of: persistence (Run keys, startup, scheduled tasks, services), registry writes,
Defender/UAC/SmartScreen changes, credential/browser/wallet/clipboard access, elevation, encoded or obfuscated
commands, or contacting hosts other than the pinned ones. Flags, all benign or "note":

| File:line | What | Severity |
| --- | --- | --- |
| `scripts/get-nvidia-sdks.ps1:104-121` | DLSS/Streamline files are checked only by an Authenticode signature whose subject contains `NVIDIA`, **not by SHA-256**. This corrects the earlier note that all downloads were hash-pinned. | Note |
| `scripts/get-nvidia-dlss.sh:37` | Linux version: no integrity check at all (prints the hash only). Not used on Windows. | Note |
| `scripts/get-d3d12.ps1:19,21` | D3D12 package and DLL SHA-256 pinned, plus a Microsoft signature check. | Good |
| `scripts/get-amd-fsr.ps1:16-18` | AMD DLLs SHA-256 pinned. | Good |
| `scripts/get-mfg-unlocker.ps1:17-18` | MFG Unlocker zip and DLL SHA-256 pinned (third-party mod; not needed on an RTX 40). | Good |
| `scripts/play-gta6-framegen.ps1:144-147` | Copies saves to `D:\victory-save-backups` (or `%USERPROFILE%\victory-save-backups`), outside `%LOCALAPPDATA%\victory`. Never cleaned up. Off with `-NoBackup`. | Note |
| `scripts/play-gta6-framegen.ps1:216-226` | Modes 5-6 set `victory.exe` to High priority (that process only, not persistent). | Benign |
| `scripts/play-rig.ps1:83-157`, `scripts/fullscreen.ps1:4-17`, `scripts/preload-window.ps1:66-75` | Fixed inline C# for window style, DPI and CPU-set preference. Not downloaded or built from strings. | Benign |
| `scripts/play-rig.ps1:222-231` | Reads (does not write) two HKLM values: GPU memory size and the GPU-scheduling setting. | Benign |
| `scripts/preload-window.ps1:16-26` | Downloads a splash image **only** if you pass `-Splash <URL>`. | Note |
| `scripts/lowspec-baseline.ps1:6-18` | Builds an old commit in a `%TEMP%` worktree with cargo (developer tool). | Note |
| All `.cmd` files, `play-steam.rs:62-69` | `powershell -ExecutionPolicy Bypass -File <repo script>`. Applies to that one run only; nothing persistent. | Benign |
| `.github/workflows/*.yml` | Moderation bots (`spam.yml`, `game-requests.yml`, `needs-logs.yml`, `title-labels.yml`) and CI. They run on GitHub, never on your PC. `title-labels.yml` uses `pull_request_target` but checks out no code. | Benign |

### Runtime behaviour of victory.exe

- **No network code of its own.** A search of all Rust code for sockets/HTTP clients found only the emulated
  networking for the game and `example.com` test URLs. `victory.exe` downloads things only by writing out
  the same audited scripts it embeds (`apps/victory/src/play.rs:41-48`) and running them with PowerShell
  (`play.rs:592-597`).
- **The game's own networking is limited to loopback (127.0.0.1)**: `crates/victory-hle/src/modules/net.rs:1-17`.
  Off-machine connects, DNS lookups and WinHTTP connects to other hosts fail.
- **Processes it starts**: PowerShell for the download scripts, copies of itself (`preload`, `warm`,
  `shader-model`), and a relaunch when the game asks for it.

### Design weaknesses (not malicious, but they shape the run guide)

| File:line | Weakness |
| --- | --- |
| `apps/victory/src/play.rs:867-890` | **Every `*.dll` in `%LOCALAPPDATA%\victory\mods` is loaded with no check**, on every start. |
| `crates/victory-gpu/src/streamline.rs:1078-1095` | `load_mod` is a plain `LoadLibraryW` (used for MFG Unlocker and the mods folder). The download hash isn't re-checked at load time. |
| `crates/victory-gpu/src/streamline.rs:1099-1120` | The runtime signature check on NVIDIA/AMD DLLs accepts **any** trusted signer and skips revocation (`WTD_REVOKE_NONE`). |
| `apps/victory/src/run.rs:439-455` | An unknown game exe only prints `build unknown (...)` and still runs under `victory run --execute`. |
| `apps/victory/src/play.rs:614-628` | If DLSS was picked in F1, the next start downloads the NVIDIA files without asking. |

## 3. Game exe risk (answer to "does guest code run on the host CPU?")

**Yes. The game exe runs as native x86-64 code inside `victory.exe`, with your account's full rights, and there is
no sandbox.**

- `crates/victory-loader/src/lib.rs:1`: "Runs a title's original x86-64 code natively, inside our process."
- `crates/victory-loader/src/windows.rs:552-557`: the loader casts the game's entry point to a function pointer and calls it.
- Real Windows DLLs are passed straight through to the game: `kernel32`, `ntdll`, `advapi32`, `ws2_32`, `winhttp`,
  `ole32` and more (`crates/victory-hle/src/host.rs:19-54`).
- File access is not confined: "any other path goes to the host unchanged"
  (`crates/victory-hle/src/modules/files.rs:4-7`).
- No AppContainer, job object, restricted token or mitigation policy appears anywhere in the code.
- The loopback-only network rule (`net.rs`) only covers the game's normal imports. Native code that wanted to
  could go around it.

**What this means:** a tampered `game_scarlett_master.exe` (or a tampered DLL in the game folder; those are loaded
with no check, `crates/victory-loader/src/windows.rs:143-194`) can do anything a program you double-click can.
That's why the game files from an untrusted release are as dangerous as `AmericasLauncher.exe`.

**Mitigations that exist:** the known retail exe is identified by BLAKE3
`b99f876b74d4a77f03af5f878223b27bd647b5c35a79d5decd9f716504239e93` (`crates/victory-game/src/lib.rs:55-56`), and
the default 1440p output refuses any other exe unless `VICTORY_ALLOW_MODDED=1`
(`apps/victory/src/native_1440p.rs:190-193`). Neither covers tampered DLLs next to the exe, and neither is a sandbox.

## 4. Dependencies (Cargo.lock)

- 100 packages: 89 from crates.io (each with a checksum in `Cargo.lock`), 11 local workspace crates, **0 from git**.
- All are widely used crates (clap, serde, syn, tracing, windows-rs, blake3, regex, toml and similar). No typosquats found.
- The only young crate is `opus-pure` 0.2.4 (pure-Rust Opus audio, used in `crates/victory-hle/src/modules/apu.rs`).
  It was created 2026-08-27 with about 306k downloads, published by an established GitHub account (since 2014).
  Its crates.io checksum `ccd077a3...23ba` matches `Cargo.lock`.

## 5. Upstream prebuilt victory.exe: Not checked

- Release `v2026.11.29.05`, built from the same commit we audited (`41adb551`). `victory.exe` is 15,810,048 bytes,
  and GitHub lists SHA-256 `80612b22a3cb76503a361caf241afd54d110c64ffc2a6e0efd9b7edb30415a3f`. It is unsigned.
- Our build from the same source is 15,683,072 bytes with a different hash. That's expected: Rust builds aren't
  byte-for-byte reproducible across machines and paths, so the hashes alone prove nothing either way.
- **Not done (sandbox only):** download, imports, strings, signature, scan, comparison with our build.

## 6. Our build: Built

| | |
| --- | --- |
| Run | <https://github.com/eldavier888/VIctory-NVIDIA/actions/runs/46349524546> |
| Artifact | `victory-windows-e9151348b10cc82e4fd317554be5b2d209084d73` (zip, expires 2027-02-28) |
| Commit built | `e9151348b10cc82e4fd317554be5b2d209084d73` = audited `41adb551` + `.github/workflows/build-windows.yml` |
| Toolchain | rustc 1.98.1 (from `rust-toolchain.toml`), `cargo build --release --locked`, `windows-latest` |
| Actions | `actions/checkout@3d3c42e5…` (v7.0.1), `actions/upload-artifact@cf430e03…` (v7.0.2), pinned to commit SHAs |
| `victory.exe` SHA-256 | **`BD5C867370B3DE7B3A227F48EFFF3F51E5A1C12ECAD965AA1C6D5DC291C34B19`** |
| Size | 15,683,072 bytes |
| Signature | None (not code-signed) |
| Imports | Windows system DLLs (`kernel32`, `user32`, `dxgi`, `d3dcompiler_47`, `xinput1_4`, `wintrust`, `bcrypt`, `hid`, `setupapi`, …), `VCRUNTIME140.dll`, and the delay-loaded `d3d12.dll` |
| Embedded URLs | `api.nuget.org/.../microsoft.direct3d.d3d12/`, `github.com/NVIDIA-RTX/Streamline/releases/download/`, `raw.githubusercontent.com/GPUOpen-LibrariesAndSDKs/FidelityFX-SDK/`, `github.com/dashdogy/MFG-Unlocker/releases/download/v`, and `github.com/clap-rs/clap/issues` (library text) |
| Scan | Windows Defender (signatures 1.463.531.0) custom scan of the downloaded artifact: **no detections**. The copy was deleted afterwards. ClamAV not run (not installed on this PC). |

The upstream CI workflow (`ci.yml`, clippy with `-D warnings`) failed on the same source because of an unused
function (`crates/victory-loader/src/crash.rs:804`). It fails upstream too. It's a lint, not a build or safety
problem, and it doesn't affect our build.

## 7. Runtime dependencies for David's PC (RTX 4070 Ti, Windows 11)

| File(s) | Needed? | Official source | Version | Published hash | Signer | Scan |
| --- | --- | --- | --- | --- | --- | --- |
| Streamline + DLSS: `sl.interposer.dll`, `sl.common.dll`, `sl.dlss.dll`, `sl.dlss_g.dll`, `sl.reflex.dll`, `sl.pcl.dll`, `nvngx_dlss.dll`, `nvngx_dlssg.dll` | Yes | [github.com/NVIDIA-RTX/Streamline](https://github.com/NVIDIA-RTX/Streamline/releases/tag/v2.14.16) | v2.14.16 | Zip `streamline-sdk-v2.14.16.zip` SHA-256 `32041e51db0cab709a271b72a352281b690c2abbd669a827809401a5dd23956b` (GitHub's asset digest). No per-DLL hashes published. | NVIDIA Corporation (checked by the script) | Not done |
| Microsoft Visual C++ 2015-2022 Redistributable (x64) | Yes, if not installed | <https://aka.ms/vs/17/release/vc_redist.x64.exe> | Latest | `CC0FF0EB1DC3F5188AE6300FAEF32BF5BEEBA4BDD6E8E445A9184072096B713B` (in Microsoft's download URL, 2026-11-29; changes with updates) | Microsoft Corporation | Not done |
| D3D12 Agility SDK `D3D12Core.dll` | **No** (Windows 10 only) | [nuget.org Microsoft.Direct3D.D3D12](https://www.nuget.org/packages/Microsoft.Direct3D.D3D12/1.614.1) | 1.614.1 | Package SHA-256 `9880AA91…EAFF2` and DLL `8A23D826…FE2D` (repo pins); NuGet SHA-512 `05BAA552…44B42F` | Microsoft Corporation | Not done |
| AMD FidelityFX, MFG Unlocker | **No** (RTX 40 has DLSS frame generation) | n/a | | | | |

## 8. What could NOT be verified

- **Step 4 (sandbox only):** the upstream prebuilt `victory.exe`: download, PE imports, strings, signature, scan, comparison.
- **Step 5 (sandbox only):** `AmericasLauncher.exe` and any game exe. Nothing was uploaded, so neither was analysed.
- **Step 6b downloads (sandbox only):** the NVIDIA DLLs and VC++ runtime weren't downloaded, signature-checked or scanned here.
  The run guide shows how to check signatures (and optionally hashes) on your own PC.
- **Line-by-line reading of all ~350 Rust source files** was not done. The Rust code was searched for networking, process
  creation, DLL loading, registry, persistence and guest-execution paths, and those parts were read.
- **Reproducibility:** our build can't be byte-compared to upstream's release, because Rust builds aren't reproducible across machines.
- **Streamline's own internal checks** on the `sl.*`/`nvngx` plugins it loads were not reviewed.
- **ClamAV** wasn't available locally; only Windows Defender scanned our build.
