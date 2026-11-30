# Feature checklist

Features working: **0 of 23** (plus 4 not applicable to an RTX 4070 Ti on Windows 11). Updated 2026-11-29T23:55:00-05:00.

Status values: Not tested / Works / Partial / Broken / Fixed in build X / N/A on my card / Blocked by game files.
Generated from `features.json`; the live site reads the same file.

| # | Feature | Status | Session | How to test | Expected |
| --- | --- | --- | --- | --- | --- |
| 1 | **Starts from victory.exe beside the dump**<br>Double-click victory.exe next to game_scarlett_master.exe and the game starts. | Not tested |  | Double-click victory.exe in the game folder. Watch the console window. | A console window opens, prints 'Log: ...', then the game window appears. |
| 2 | **Genuine game exe recognised**<br>The known v1.0.2.1 exe is identified by its BLAKE3 hash. | Not tested |  | Read the console's 'build' line at the start. | build Xbox Series master (b99f876b...). 'build unknown' = stop at once. |
| 3 | **DLSS files fetched on first start**<br>First start asks once to download NVIDIA's DLSS files from NVIDIA's GitHub. | Not tested |  | Answer y to the first-start question. Then run the signature check in RUN_GUIDE.md. | 8 DLLs in %LOCALAPPDATA%\victory\nvidia-sdk\Streamline\bin\x64, all 'Valid', signed by NVIDIA Corporation. |
| 4 | **Shader warm-up on first start**<br>The first start of a new build makes every shader before the first frame, once per build. | Not tested |  | First start: wait. Second start: note whether it goes straight in. | First start takes a while (it says so); later starts are quick. |
| 5 | **Series X profile at 2560x1440**<br>Default: Series X profile, native 2560x1440 output. | Not tested |  | F3 panel, or the start notice, shows the output size. | 2560x1440 output, fills the G8 without stretching. |
| 6 | **DLSS upscaling (Quality/Balanced/Performance/DLAA)**<br>DLSS replaces the game's own upscaler; mode chosen in F1. | Not tested |  | F1 > DLSS > QUALITY, save and restart. Then try BALANCED. | Sharp picture; F3 shows DLSS on; FPS changes between modes. |
| 7 | **DLSS frame generation 2X**<br>RTX 40 cards get DLSS frame generation at 2x. | Not tested |  | F1 > FRAME GENERATION > 2X, FRAME GEN TYPE > DLSS, save and restart. Click into the game window. | Top-left line shows FPS and FG about double (e.g. FPS: 28 FG: 56). |
| 8 | **DLSS frame generation 3X-6X**<br>More than 2x needs an RTX 50. | N/A on my card |  | None. | Not available on an RTX 4070 Ti. |
| 9 | **AMD FSR 3 frame generation**<br>For RTX 20/30 cards without DLSS frame generation. | N/A on my card |  | None. | Not needed: the RTX 4070 Ti uses DLSS frame generation. |
| 10 | **MFG Unlocker mod**<br>Third-party mod for RTX 20/30. | N/A on my card |  | None. Keep it OFF. | Not used (third-party, loaded without checks). |
| 11 | **F1 settings menu**<br>F1 opens settings; SAVE AND RESTART NOW and SAVE AND CLOSE GAME apply them; LIVE rows change at once. | Not tested |  | Press F1, change FPS AT THE TOP, use SAVE AND RESTART NOW. | Menu opens; the change survives a restart. |
| 12 | **F3 stats panel**<br>F3 shows frame rate, frame time, frame generation, draws, GPU, RAM and VRAM. | Not tested |  | Press F3 in play. Note the numbers in notes.md. | Panel appears with live numbers. |
| 13 | **Frame rate line at the top**<br>Top-left shows frames rendered (and shown with frame generation). | Not tested |  | F1 > FPS AT THE TOP > ON. | e.g. 'FPS: 28.4  FG: 56.8'. |
| 14 | **Frame rate above 30 fps**<br>The game's own 30 fps lock is lifted by default (FRAME RATE CAP: NONE), in memory only. | Not tested |  | F1 > FRAME RATE CAP > NONE. Drive a car, walk, watch a cutscene, check a mission timer. | Rendered FPS can exceed 30 with no fast-forward, desync or broken physics. Any of those: cap to 30 and report. |
| 15 | **Borderless full screen**<br>FULLSCREEN (NO BORDER) in F1; Alt+Enter toggles it. | Not tested |  | Press Alt+Enter. | Fills the screen without a border; Alt+Enter goes back. |
| 16 | **Keyboard and mouse (native 1:1 aiming)**<br>WASD and mouse aiming on foot and in vehicles; cursor released in menus. | Not tested |  | Walk, aim, shoot, drive with W/S/A/D, open the map. | Smooth camera; keys as listed in the README; cursor frees in menus. |
| 17 | **Xbox / PlayStation controller**<br>XInput pads, PS4/PS5 pads and generic HID pads. | Not tested |  | Plug in a controller before starting (MOUSE AND KEYBOARD OFF in F1). | All buttons and sticks work. |
| 18 | **Key bindings menu**<br>F1 > KEY BINDINGS: pick a row, press a key to assign. | Not tested |  | Rebind one key, restart, check it stuck. | The new key works after restart. |
| 19 | **F8 / F9 / [ ] hotkeys**<br>F8 vehicle camera auto-center, F9 mouse capture, [ and ] mouse sensitivity. | Not tested |  | Press each in play. | Each does what it says, live. |
| 20 | **Saving and loading**<br>Saves are kept under %LOCALAPPDATA%\VIctory\data\7952987A. | Not tested |  | Save in game, close with F1 > SAVE AND CLOSE GAME, restart, load the save. | Progress is there after restart. |
| 21 | **Shader preload**<br>F1 > PRELOAD SHADERS builds shaders ahead to stop missing faces/objects on first loads. | Not tested |  | Run it once, then play the same area. | Fewer stutters and missing objects. |
| 22 | **Open water without dark blocks**<br>Two water light programs are left out on NVIDIA so the sea has no dark tiles. | Not tested |  | Look at open water / ride a boat. | No dark square blocks on the water (water a bit darker and bluer). |
| 23 | **Screen stays on with a controller**<br>Windows doesn't turn the display off mid-session. | Not tested |  | Play with a controller longer than the display timeout. | Screen stays on. |
| 24 | **Play and crash logs written**<br>Logs in %LOCALAPPDATA%\victory\logs and crashes.log in the data folder. | Not tested |  | After a session, look in those folders. | A new victory-nvidia-play-*.log per start. |
| 25 | **Game stays offline (safety)**<br>The game can only reach 127.0.0.1; its crash reporter is blocked. | Not tested |  | Task Manager > Performance or Resource Monitor > Network while in menus. | No remote connections for victory.exe. Log may show 'HTTP connection blocked destination=submit.backtrace.io:443' (normal). |
| 26 | **Series S profile (fallback)**<br>F1 > CONSOLE > SERIES S (FASTER): lighter profile. | Not tested |  | Only if Series X is too slow: switch and compare FPS. | Higher FPS, softer picture. |
| 27 | **Windows 10 D3D12 runtime**<br>Windows 10 needs Microsoft's newer D3D12Core.dll. | N/A on my card |  | None. | Not needed on Windows 11. |
