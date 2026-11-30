# Safety report: GTA VI on PC via VIctory-NVIDIA

Date: 2026-11-29 (America/Toronto), updated 2026-11-30 with the GitHub Actions verification results.
Author: Cursor / Opus 5.5. Static review only. Nothing was run on David's PC except reading files, git, the GitHub CLI
and a Windows Defender scan; all downloads of third-party binaries happened on GitHub's runners.
`victory.exe` and the game were never run.

## Summary

| Item | Verdict | One-line reason |
| --- | --- | --- |
| Skidrow release / `AmericasLauncher.exe` | **DON'T RUN (Unverified)** | Not in any open-source repo, unsigned, can install other software. Not analysed, because no copy was provided. |
| Fork source, commit `41adb55167fa778fcaa5dc36fa18a1fa8dacd657` | **Clean** | No malicious code. There are real design weaknesses, listed below, but nothing hidden or hostile. |
| Upstream prebuilt `victory.exe` (v2026.11.29.05) | **Clean** | Hash matches, Defender + ClamAV clean, same URLs/hosts as our build. Unsigned; we still use our own build. |
| Our GitHub Actions build | **Built** | SHA-256 `BD5C867370B3DE7B3A227F48EFFF3F51E5A1C12ECAD965AA1C6D5DC291C34B19`. Static check clean, Defender clean. |
| Dependencies (NVIDIA DLSS/Streamline, VC++ runtime, D3D12) | **Clean** | All official, validly vendor-signed, pinned hashes match, Defender + ClamAV clean (checked on GitHub runners). |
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

## 5. Upstream prebuilt victory.exe: Clean (still use our build)

Checked on GitHub's runners in verification run
[46354771300](https://github.com/eldavier888/gta6-port-check/actions/runs/46354771300) (2026-11-29). Results are in
[`verification/run-46354771300/`](verification/run-46354771300/). The file was never run.

| | Upstream release (v2026.11.29.05) | Our source rebuilt in the same run |
| --- | --- | --- |
| SHA-256 | `80612B22A3CB76503A361CAF241AFD54D110C64FFC2A6E0EFD9B7EDB30415A3F` (matches GitHub's record) | `F78DA87E…D489A` (see note) |
| Size | 15,810,048 bytes | 15,683,072 bytes |
| Signature | NotSigned | NotSigned |
| Delay-loaded DLLs | `d3d12.dll` | `d3d12.dll` |
| Embedded hosts | `api.nuget.org`, `github.com`, `raw.githubusercontent.com` | the same three |
| Embedded URLs | identical sets | identical sets |
| Defender (signatures 1.463.531.0) | no threats | no threats |
| ClamAV 1.5.4 (3,628,222 signatures) | OK | OK |

- **Import difference:** our build also imports `vcruntime140.dll` and six `api-ms-win-crt-*` DLLs. Upstream doesn't,
  because it links Microsoft's C runtime statically (a build setting, not a code difference). That also explains
  the ~127 KB size difference. Every other import DLL is the same (full lists: `imports-*.txt`).
- **Judgement:** the differences fit the same source built with a static C runtime. No added hosts, URLs or imports.
  It can't be proven byte-for-byte (Rust builds aren't reproducible across machines), so the guide still uses our build.
- Note: the rebuild in this run has a different hash from our published build `BD5C8673…` because it was compiled in a
  different folder (paths end up in the exe). The published `BD5C8673…` artifact remains the one to use.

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

**Verdict: Clean.** Every file came from its official source, carries a valid vendor signature, matched every pinned
hash, and both Defender and ClamAV found nothing (verification run
[46354771300](https://github.com/eldavier888/gta6-port-check/actions/runs/46354771300); nothing was executed).

| File | Needed? | Source / version | SHA-256 | Signature | Defender / ClamAV |
| --- | --- | --- | --- | --- | --- |
| `streamline-sdk-v2.14.16.zip` | (container) | [NVIDIA-RTX/Streamline v2.14.16](https://github.com/NVIDIA-RTX/Streamline/releases/tag/v2.14.16) | `32041E51DB0CAB709A271B72A352281B690C2ABBD669A827809401A5DD23956B` (matches GitHub's digest) | n/a | clean / OK |
| `sl.interposer.dll` | Yes | Streamline 2.14.16.0 | `B1D7395AEBD7B9722841D64DCF7433680020B6A8E421F851C16D5BA0C2182EDF` | Valid, NVIDIA Corporation | clean / OK |
| `sl.common.dll` | Yes | Streamline 2.14.16.0 | `38EEA3B4209AFC455636EA372B5933D65FCC13BECEC6C84D101DCFC4D8648F75` | Valid, NVIDIA Corporation | clean / OK |
| `sl.dlss.dll` | Yes | Streamline 2.14.16.0 | `18871EEA87C90345DA97D8109FAA81EA7D5840E8D99B51B55B0E46CFA177F84E` | Valid, NVIDIA Corporation | clean / OK |
| `sl.dlss_g.dll` | Yes | Streamline 2.14.16.0 | `3ED9538DF724993BEA8A050195A6A78B9C8C8A566D5B05ADE477AAB3C390E90F` | Valid, NVIDIA Corporation | clean / OK |
| `sl.reflex.dll` | Yes | Streamline 2.14.16.0 | `443577E869352436FF7EC8F4D9C90418D3E95368436CE219261E0F4F07A38122` | Valid, NVIDIA Corporation | clean / OK |
| `sl.pcl.dll` | Yes | Streamline 2.14.16.0 | `5698C38E722318681F215C9FE68E45B9BEDD51378ACC699D8EEE26E961E57770` | Valid, NVIDIA Corporation | clean / OK |
| `nvngx_dlss.dll` | Yes | DLSS 310.9.16.0 | `D00B5B0AB29C3CA101B70C3A5ECB3A01B7EF33766A3383A28A18623083E6123E` | Valid, NVIDIA Corporation | clean / OK |
| `nvngx_dlssg.dll` | Yes | DLSS-G 310.9.16.0 | `8D59D49B36410DD6B62FEF2503A5871D347415BD85D943FA0848563A95DD50C7` | Valid, NVIDIA Corporation | clean / OK |
| `VC_redist.x64.exe` | Yes, if not installed | <https://aka.ms/vs/17/release/vc_redist.x64.exe>, 14.44.35211.0 | `CC0FF0EB1DC3F5188AE6300FAEF32BF5BEEBA4BDD6E8E445A9184072096B713B` | Valid, Microsoft Corporation | clean / OK |
| `microsoft.direct3d.d3d12.1.614.1.nupkg` | No (Windows 10 only) | nuget.org | `9880AA91602DD51DD6CF7911A2BCA7A2323513B15338573CDE014B3356EEAFF2` (matches repo pin) | n/a | clean / OK |
| `D3D12Core.dll` | No (Windows 10 only) | 1.614.1 | `8A23D826B25B4329522FF451CB52B7F2B34D7F2913CFEB878371CE8BD765FE2D` (matches repo pin) | Valid, Microsoft Corporation | clean / OK |
| AMD FidelityFX, MFG Unlocker | No (RTX 40 has DLSS frame generation) | not checked | | | |

The NVIDIA DLLs have no hash pinned by the project or published by NVIDIA per file. The hashes above are the ones in
NVIDIA's official v2.14.16 zip (whose own hash matches GitHub's record), so you can compare yours against them.

## 8. What could NOT be verified

- **Step 5:** `AmericasLauncher.exe` and any game exe. Nothing was provided, so neither was analysed.
- **Upstream exe, byte-for-byte:** it can only be shown consistent with the source (same URLs, hosts, imports apart
  from the static C runtime), not identical to a build of it.
- **Behaviour at run time:** nothing was ever executed. Scans and static checks can't rule out everything a program
  could do when run; that's why the guide uses a separate standard account.
- **Line-by-line reading of all ~350 Rust source files** was not done. The Rust code was searched for networking, process
  creation, DLL loading, registry, persistence and guest-execution paths, and those parts were read.
- **Reproducibility:** our build can't be byte-compared to upstream's release, because Rust builds aren't reproducible across machines.
- **Streamline's own internal checks** on the `sl.*`/`nvngx` plugins it loads were not reviewed.
- **ClamAV** scanned our source rebuilt in the verification run (clean), not the exact published `BD5C8673…` file;
  that one was scanned by Windows Defender only.
