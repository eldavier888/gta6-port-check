# Run guide: VIctory-NVIDIA on David's PC, the safe way

For: Windows 11, Intel i9-14900K, NVIDIA RTX 4070 Ti, Samsung Odyssey G8.
Everything here is copy-paste or click. Nothing in this guide uses the Skidrow release.

> **Read this first.** VIctory runs the game's own `.exe` directly on your PC's CPU, with your account's
> full rights and no sandbox (see [SAFETY_REPORT.md](SAFETY_REPORT.md), "Game exe risk"). That means the game
> files are as dangerous as any program you download. **Only use your own dump of the Xbox Series build
> v1.0.2.1 from an Xbox you own.** Game files from anywhere else can contain tampered code that runs on your PC.

---

## 1. Make a separate, clean Windows account (once, about 5 minutes)

Do all of the playing from a second Windows account. If anything goes wrong, you delete that account and
your main one is untouched.

1. Press **Start**, type `Other users`, open **Other users**.
2. Click **Add account** → **I don't have this person's sign-in information** → **Add a user without a Microsoft account**.
3. Name it `Gaming`, give it a password, click **Next**.
4. Leave it as a **Standard User**. Do not make it an administrator.
5. Sign in to `Gaming` once. In that account:
   - Do **not** sign in to your browser, password manager, Discord, Steam, GitHub, email, or any crypto wallet.
   - Do **not** copy any dev tools, SSH keys, tokens or saved passwords into it.
   - Leave **Windows Security** (Defender) on. Check: Start → `Windows Security` → **Virus & threat protection** should say "No action needed".

Your main account is where you keep logins and code. The `Gaming` account only ever holds the game, `victory.exe`, and its settings.

## 2. Get our victory.exe (built by GitHub, from the audited source)

We don't use the upstream prebuilt `victory.exe`, and we never use anything from Skidrow.

**Easy way (you and a friend):** open PowerShell and paste this. It downloads the verified file to the Desktop, checks the hash, and checks the PC. Details are in [SETUP.md](SETUP.md).

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -Command "irm https://raw.githubusercontent.com/eldavier888/gta6-port-check/main/setup.ps1 | iex"
```

**Manual way:**

1. Sign in to github.com (in your **main** account is fine for this step) and open the build run:
   <https://github.com/eldavier888/VIctory-NVIDIA/actions/runs/46349524546> (built from commit `e9151348`, which is the audited source `41adb551` plus only the build workflow file).
2. Scroll to **Artifacts** at the bottom and click **victory-windows-e9151348b10cc82e4fd317554be5b2d209084d73** (direct link: <https://github.com/eldavier888/VIctory-NVIDIA/actions/runs/46349524546/artifacts/15345797360>). A `.zip` downloads.
3. **Save a backup copy now.** GitHub deletes artifacts after 90 days. Copy the `.zip` to a USB stick or cloud folder.
4. Unzip it. You get `victory.exe` and `SHA256.txt`.
5. Check it's the exact file GitHub built. Open **PowerShell** (Start → type `PowerShell` → Enter), then paste
   this, changing the path to where you unzipped it:

   ```powershell
   (Get-FileHash "$env:USERPROFILE\Downloads\victory-build\victory.exe" -Algorithm SHA256).Hash
   ```

   It must print exactly:

   ```
   BD5C867370B3DE7B3A227F48EFFF3F51E5A1C12ECAD965AA1C6D5DC291C34B19
   ```

   If it prints anything else, **stop** and don't use that file.

6. Copy `victory.exe` to a folder the `Gaming` account can read, for example `C:\Games\GTA6\` (step 4 below).

## 3. Prerequisites

| What | Do you need it? | How to check |
| --- | --- | --- |
| Windows 11 | Yes (you have it) | Start → `winver` |
| NVIDIA driver, recent | Yes | Install only from [nvidia.com/drivers](https://www.nvidia.com/Download/index.aspx) or the NVIDIA App. |
| Hardware-accelerated GPU scheduling | Yes, for frame generation | Start → `Graphics settings` → **Hardware-accelerated GPU scheduling: On**, then restart. |
| 32 GB of RAM or more, game on an SSD | Recommended by the project | Start → `About your PC` → Installed RAM. |
| Microsoft Visual C++ runtime (x64) | **Yes** (our build imports `VCRUNTIME140.dll`) | Start → `Installed apps` → search `Visual C++`: you need **Microsoft Visual C++ 2015-2022 Redistributable (x64)**, any recent version. If it's missing, see below. |
| D3D12 Agility SDK (`D3D12Core.dll`) | **No.** Windows 10 only. | Skip it on Windows 11. |
| AMD FidelityFX, MFG Unlocker | **No.** Not for an RTX 40. | Never turn on **MFG UNLOCKER** in the F1 menu. |

### Microsoft Visual C++ runtime (only if it's missing)

Most PCs with games already have it. If yours doesn't (the game says `VCRUNTIME140.dll was not found`):

1. In your **main** (admin) account, download it only from Microsoft: <https://aka.ms/vs/17/release/vc_redist.x64.exe>.
2. Before running it, check Microsoft signed it (PowerShell):

   ```powershell
   Get-AuthenticodeSignature "$env:USERPROFILE\Downloads\VC_redist.x64.exe" | Format-List Status, SignerCertificate
   ```

   It must say **Status: Valid** and **CN=Microsoft Corporation**. On 2026-11-29 Microsoft's link gave version
   14.44.35211.0 with SHA-256 `CC0FF0EB1DC3F5188AE6300FAEF32BF5BEEBA4BDD6E8E445A9184072096B713B`, which we verified on
   GitHub's runners (valid Microsoft signature, Defender and ClamAV clean). Check yours with
   `(Get-FileHash "$env:USERPROFILE\Downloads\VC_redist.x64.exe").Hash`. Microsoft updates this file now and then, so
   a different hash **with a valid Microsoft signature** is also fine.
3. Run it and click Install.

### NVIDIA DLSS and frame generation files

`victory.exe` asks on its first start whether to download them. Say **y**. It gets them from NVIDIA's own GitHub
([NVIDIA-RTX/Streamline](https://github.com/NVIDIA-RTX/Streamline), release **v2.14.16**) and deletes any file
that isn't validly signed by NVIDIA. They land in `%LOCALAPPDATA%\victory\nvidia-sdk\Streamline\bin\x64`.

Double-check them afterwards (in the `Gaming` account, in PowerShell):

```powershell
Get-ChildItem "$env:LOCALAPPDATA\victory\nvidia-sdk\Streamline\bin\x64\*.dll" |
  ForEach-Object { $s = Get-AuthenticodeSignature $_.FullName
    '{0,-20} {1,-6} {2}' -f $_.Name, $s.Status, $s.SignerCertificate.Subject }
```

Every line must say **Valid** and **O=NVIDIA Corporation**. If any line says something else, delete that folder
and don't play until you've asked.

Then compare their hashes with the ones we verified on GitHub's runners (taken from NVIDIA's official v2.14.16
release; all validly signed by NVIDIA, Defender and ClamAV clean). Paste this whole block into PowerShell:

```powershell
$want = @{
  'sl.interposer.dll' = 'B1D7395AEBD7B9722841D64DCF7433680020B6A8E421F851C16D5BA0C2182EDF'
  'sl.common.dll'     = '38EEA3B4209AFC455636EA372B5933D65FCC13BECEC6C84D101DCFC4D8648F75'
  'sl.dlss.dll'       = '18871EEA87C90345DA97D8109FAA81EA7D5840E8D99B51B55B0E46CFA177F84E'
  'sl.dlss_g.dll'     = '3ED9538DF724993BEA8A050195A6A78B9C8C8A566D5B05ADE477AAB3C390E90F'
  'sl.reflex.dll'     = '443577E869352436FF7EC8F4D9C90418D3E95368436CE219261E0F4F07A38122'
  'sl.pcl.dll'        = '5698C38E722318681F215C9FE68E45B9BEDD51378ACC699D8EEE26E961E57770'
  'nvngx_dlss.dll'    = 'D00B5B0AB29C3CA101B70C3A5ECB3A01B7EF33766A3383A28A18623083E6123E'
  'nvngx_dlssg.dll'   = '8D59D49B36410DD6B62FEF2503A5871D347415BD85D943FA0848563A95DD50C7'
}
$dir = "$env:LOCALAPPDATA\victory\nvidia-sdk\Streamline\bin\x64"
foreach ($n in $want.Keys) {
  $p = Join-Path $dir $n
  $ok = (Test-Path $p) -and ((Get-FileHash $p -Algorithm SHA256).Hash -eq $want[$n])
  '{0,-18} {1}' -f $n, $(if ($ok) { 'MATCH' } else { 'DIFFERENT OR MISSING - stop' })
}
```

All eight lines must say **MATCH**. Any other line: delete that folder and don't play until you've asked.
(The full table of hashes is in [SAFETY_REPORT.md](SAFETY_REPORT.md), section 7.)

## 4. Game files: your own dump only

1. Use **only** your own dump of **GTA VI, Xbox Series build v1.0.2.1**, made from an Xbox you own.
   Don't use files from torrents, repacks, "PC port" sites, Discord or anyone else. Those can carry tampered code that
   VIctory will run on your PC with your rights.
2. Put the dump folder somewhere the `Gaming` account can read, e.g. `C:\Games\GTA6\` (the folder with
   `game_scarlett_master.exe` in it). Put our `victory.exe` in that same folder, next to `game_scarlett_master.exe`.
3. **Check the game exe against a second copy.** If you dumped it twice (or have a copy on a second drive),
   both must give the same SHA-256:

   ```powershell
   (Get-FileHash "C:\Games\GTA6\game_scarlett_master.exe" -Algorithm SHA256).Hash
   (Get-FileHash "D:\Backup\GTA6\game_scarlett_master.exe" -Algorithm SHA256).Hash
   ```

   Different results mean one copy has been changed. Don't run either until you know why.
4. VIctory also knows the genuine exe. The source lists its BLAKE3 hash as
   `b99f876b74d4a77f03af5f878223b27bd647b5c35a79d5decd9f716504239e93`. When the game starts, the console window prints a
   `build` line: it must say **`build Xbox Series master (b99f876b…)`**. If it says **`build unknown`**, close it at once.
   The default 1440p mode refuses an unknown exe by itself, so if it starts at all in that mode, the exe is the known one.
   Never set `VICTORY_ALLOW_MODDED=1`.

## 5. First launch (in the `Gaming` account)

### Before you start: a 2-minute checklist

| Check | How | Must be |
| --- | --- | --- |
| Windows version | Start → type `winver` → Enter | **Windows 11**. (Windows 10 would also need Microsoft's D3D12 runtime; on 11 you skip that.) |
| NVIDIA driver | Right-click the desktop → NVIDIA Control Panel → Help → System Information, or the NVIDIA App | The **latest Game Ready driver**, installed from nvidia.com or the NVIDIA App only. |
| GPU scheduling | Start → `Graphics settings` → Advanced/Default graphics settings | **Hardware-accelerated GPU scheduling: On** (restart after changing). Frame generation needs it. |
| VC++ runtime | Start → `Installed apps` → search `Visual C++` | **Microsoft Visual C++ 2015-2022 Redistributable (x64)** listed (section 3 if not). |
| Our victory.exe | PowerShell, in the game folder: `(Get-FileHash .\victory.exe -Algorithm SHA256).Hash` | `BD5C867370B3DE7B3A227F48EFFF3F51E5A1C12ECAD965AA1C6D5DC291C34B19` |
| Game exe | Section 4 step 3 (compare with a second, independent copy of your own dump) | Both hashes identical. |
| File placement | Open the game folder | `victory.exe` sits **in the same folder** as `game_scarlett_master.exe`. |

To open PowerShell in the game folder: open the folder in File Explorer, click the address bar, type `powershell`, press Enter.

### Start it

1. Sign in to `Gaming`.
2. Open the game folder and double-click `victory.exe`. Windows may warn that the publisher is unknown, because our
   build isn't code-signed. You checked its SHA-256 above, so click **More info → Run anyway**.
3. A black console window opens. In its first lines, check:
   - `Log: C:\Users\...\AppData\Local\victory\logs\victory-nvidia-play-....log`: where this run's log goes.
   - `build          Xbox Series master (b99f876b…)`. **If it says `build unknown`, close the window at once.**
4. **First-start question:** `NVIDIA's DLSS and frame generation files are not on this PC yet ... Download them now? [Y/n]`
   → press **Enter** (yes). It downloads about 70 MB from NVIDIA's GitHub and checks NVIDIA's signature on each file.
   Afterwards, run the signature check in section 3.
   - If you ever see `Turn MFG Unlocker on? [y/N]`, press **Enter** (no). It shouldn't appear on an RTX 40.
   - If it says `No NVIDIA files: running without DLSS`, the download was skipped. That's fixable later with
     `victory.exe get-dlss`.
5. **Shader warm-up:** the first start of a new build translates and builds every shader before the first frame, and
   says so in the console. This can take many minutes. Let it finish; it happens once per build.
   (Some builds instead play about 20 seconds and restart by themselves. If it closes and doesn't come back, start
   `victory.exe` again.)
6. **What success looks like in the first 30 seconds:** the game window opens, and the top of the picture shows a
   notice for about 30 seconds. With frame generation set up it should read
   **`FRAME GEN: DLSS, SUPPORTED HERE (F1 MENU: 2X-6X)`** and **`MORE THAN 2X NEEDS AN RTX 50 CARD`** (normal for your card).
   If it says `DLSS FRAME GEN: WINDOWS GPU SCHEDULING (HAGS) IS OFF` or `NVIDIA DRIVER IS OUT OF DATE`, fix that
   and restart.
7. **Stuck on an account picker?** Press **Enter** (or **A** on an Xbox controller). It picks the offline local user.
8. Press **F1**, set the settings from section 6, then choose **SAVE AND RESTART NOW**.
9. Play a few minutes. Press **F3** for the stats panel and note the FPS numbers.

### After every play session (so the next fix can be found)

Copy these from the `Gaming` account into `E:\Repos\GTA 6 Project\playtest\session-01\` (then `session-02`, …),
via a USB stick or a shared folder:

- everything in `%LOCALAPPDATA%\victory\logs\` from that day,
- `%LOCALAPPDATA%\VIctory\data\7952987A\crashes.log` (if it exists),
- the newest `*.crash.log` in `%LOCALAPPDATA%\VIctory\data\7952987A\temp\` (if any),
- a `notes.md` you write: what you did, how far you got, what broke, the FPS you saw (F3).

Then type **next** in the Cursor chat.

## 6. Settings for an RTX 4070 Ti and an Odyssey G8

Press **F1** in the game for the settings menu (arrow keys pick and change, Enter confirms). Most of these take
effect at the next start, so save and restart after changing them.

| Setting (F1) | Pick | Why |
| --- | --- | --- |
| CONSOLE | **SERIES X** | The sharper profile; your card handles it. |
| SERIES X PICTURE | **2560X1440** | What the project tests. `3840X2160` is much heavier on a 4070 Ti. |
| DLSS | **QUALITY** | Best picture at 1440p. If it's not smooth, try **BALANCED**. |
| FRAME GEN TYPE | **DLSS** | Your card has NVIDIA frame generation. |
| FRAME GENERATION | **2X** | RTX 40 cards do 2x at most. Don't pick 3X to 6X. |
| MFG UNLOCKER (MOD, RTX 20/30) | **OFF** | A third-party mod for older cards, loaded without any check. |
| FORCE 3X ON RTX 40 (MOD) | **OFF** | Same third-party mod. Not supported by NVIDIA on your card. |
| FRAME RATE CAP | **NONE** | Let G-SYNC handle pacing (below). The game renders about 26-30 fps; frame generation doubles what you see. |
| FULLSCREEN (NO BORDER) | **ON** | Borderless full screen. Alt+Enter also toggles it. |
| RAY TRACING | **OFF** | The project says it's slow and broken right now. |
| FRAME GEN PAUSED IN MOVIES | leave **OFF** | The code notes that ON leaves frame generation off for the whole game. |

Monitor and Windows:

- The game outputs **2560x1440**, the G8's native resolution, so it's pixel-for-pixel. Keep Windows at 2560x1440 and
  the monitor at its highest refresh rate.
- **Frame rate:** the game's own 30 fps lock is already lifted (FRAME RATE CAP: NONE), so the rendered rate is
  limited only by speed. Expect roughly 26-35 fps rendered, and about double shown with frame generation 2X.
  If driving, cutscenes or timers ever look sped up or out of sync, set FRAME RATE CAP to **30 (THE GAME)** and note it.
- Play in **borderless full screen**: press **Alt+Enter**. Exclusive full screen isn't used.
- Turn on **Adaptive-Sync / FreeSync Premium Pro** in the monitor's menu and **G-SYNC Compatible** in the NVIDIA
  Control Panel (Display → Set up G-SYNC). This keeps frame generation smooth without a cap.
- Frame generation only works while the game window has focus, and takes about a second to kick in.
- If you're short of graphics memory (the 4070 Ti has 12 GB), the start screen says so; turn frame generation off
  first, then try **DLSS BALANCED**.

## 7. Never do these

- Never run `AmericasLauncher.exe`, any "fix", "crack", "helper", "patch" or "DLL fix" `.exe`, or anything from the
  Skidrow release or links in GitHub issues/comments.
- Never put DLLs into `%LOCALAPPDATA%\victory\mods`. VIctory loads every DLL in that folder with no check.
- Never put a `d3d12.dll` or `dxgi.dll` next to `victory.exe`.
- Never turn off Windows Security or add exclusions for the game folder.
- Never use your main account to play.

## 8. Signs something is wrong, and what to do

Warning signs:

- A new startup entry: Start → `Startup apps` shows something new, or Task Manager → **Startup apps** has an entry you didn't add.
- A new scheduled task: Start → `Task Scheduler` → Task Scheduler Library has something recent you don't recognise.
- **Network traffic while sitting in menus.** VIctory blocks the game from reaching the internet (it only allows
  127.0.0.1), so `victory.exe` should show **0 Mbps** network in Task Manager → Performance/Processes (or
  Resource Monitor → Network). Any remote address for `victory.exe` means the exe is not behaving as audited.
- Windows Security alerts, new browser extensions, or password-reset emails.

What to do:

1. Close the game. Disconnect from the internet.
2. Sign in to your **main** account, open **Other users**, and **remove** the `Gaming` account (choose "Delete account and data").
3. Run a **Microsoft Defender Offline scan** (Windows Security → Virus & threat protection → Scan options → Microsoft Defender Offline scan).
4. If anything turned up, change your important passwords from a different device.

## 9. If it crashes: where the logs are and what to send

Paste `%LOCALAPPDATA%` into File Explorer's address bar (in the `Gaming` account). Send these, from the run that went wrong:

1. The play log: `%LOCALAPPDATA%\victory\logs\victory-nvidia-play-<date>-<time>-<number>.log` (newest one). The console
   window also prints its path on the `Log: ...` line at the start.
2. The crash log: `%LOCALAPPDATA%\VIctory\data\7952987A\crashes.log`, plus, if there is one from that run, the newest
   `victory-<date>-<time>-<number>.crash.log` in `%LOCALAPPDATA%\VIctory\data\7952987A\temp\`.
3. Say: GPU (RTX 4070 Ti), Windows 11, and the build: our GitHub Actions build from commit `e9151348` (run 46349524546).

Before sending, open the logs in Notepad and check they don't contain anything private. Common errors are answered in
the project's [troubleshooting guide](https://github.com/eldavier888/VIctory-NVIDIA/blob/main/docs/troubleshooting.md).
