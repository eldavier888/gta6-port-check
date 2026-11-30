# Tuning notes: RTX 4070 Ti, i9-14900K, Odyssey G8 (2560x1440), Windows 11

Measured results go here, one session at a time. Nothing has been measured on David's PC yet.

## Recommended starting settings (not yet measured)

| F1 setting | Value |
| --- | --- |
| CONSOLE | SERIES X |
| SERIES X PICTURE | 2560X1440 |
| DLSS | QUALITY |
| FRAME GEN TYPE | DLSS |
| FRAME GENERATION | OFF for session 1 (baseline), then 2X |
| FRAME RATE CAP | NONE (the default) |
| FULLSCREEN (NO BORDER) | ON |
| RAY TRACING | OFF |
| MFG UNLOCKER / FORCE 3X ON RTX 40 | OFF (never) |

Windows/driver: hardware-accelerated GPU scheduling ON (required for DLSS frame generation), G-SYNC Compatible ON
for the G8, NVIDIA power mode "Prefer maximum performance" (one change per session, see B4).

## Measured results per session

| Session | Build (SHA-256) | Settings changed | F3: FPS rendered / shown, frame time | Result |
| --- | --- | --- | --- | --- |
| (none yet) | | | | |

## What made things worse

(none yet)

## B5: Frame rate above 30 fps, investigation (source only, no changes made)

**Answer: the ~30 fps is (1) performance. The game's own 30 fps lock, case (3), is already lifted by VIctory by
default, without changing any game file.**

Evidence (fork commit 41adb551):

- The game's lock: the title keeps a 30 fps frame rate in its settings, turns it into a 33,333 µs frame interval and
  also runs a limiter of its own on the performance counter (`crates/victory-loader/src/frame_rate.rs` lines 5-33).
- How VIctory lifts it: at load, in memory only, the two reads of that setting become the rate asked for, so the
  title's frame time, interval and own limiter follow it. Each patch site is checked by length and BLAKE3 hash first,
  and if any site differs, none is changed (`frame_rate.rs` lines 35-42). The game files on disk are untouched.
- Game timing: the simulation step is the real time since the last frame, at least `1 / rate` and at most 1/15 s
  (`frame_rate.rs` lines 27-33). The patch makes that minimum follow the new rate too, so a faster frame rate is
  "a higher frame rate, not a faster game" (`crates/victory-gpu/src/frame.rs` lines 80-86).
- Default: the built-in launcher's `--fps` defaults to 1000 = no cap (`apps/victory/src/play.rs` lines 228-230) and
  sets `VICTORY_FRAME_INTERVAL_US` from it (`play.rs` line 503). F1 already has **FRAME RATE CAP**:
  NONE / 120 / 60 / 30 (THE GAME), first value NONE (`crates/victory-gpu/src/host/menu.rs` line 244).
- The project says so too: "The 30 frames a second were the title's own frame interval, not the layer's limit: found,
  and lifted" (README lines 383-384), and measures 26-30 fps *rendered* on an RTX 5070 at 2560x1440 DLSS Quality
  (README lines 467-476). That's the GPU's speed, not a cap.

What this means for the plan:

- B5c (add an F1 "FRAME CAP" 30 / 60 / Uncapped): **already exists** upstream as FRAME RATE CAP, so no code change is
  needed. The default (NONE) is upstream's and stays as is.
- B5b stays the preferred route: DLSS frame generation 2X roughly doubles the frames shown.
- B5d timing test plan still applies above 30 fps rendered, because the title scales some per-frame amounts by rate
  (`frame_rate.rs` lines 24-25). Check in a session: driving and car handling, on-foot animation speed, cutscene lip
  and audio sync, mission timers, menus. If anything runs fast or desyncs, set FRAME RATE CAP to **30 (THE GAME)**
  and note it here.

Status: **Investigated (source).** Not yet measured in play.
