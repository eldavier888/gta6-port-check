# Fixes and builds

Only run builds listed here. Each one is built by GitHub Actions from David's fork; check its SHA-256 before use.

## Builds

| Build | Branch / commit | Actions run | victory.exe SHA-256 | What's in it |
| --- | --- | --- | --- | --- |
| Base | `main` @ `e9151348` (audited `41adb551` + build workflow) | [46349524546](https://github.com/eldavier888/VIctory-NVIDIA/actions/runs/46349524546) | `BD5C867370B3DE7B3A227F48EFFF3F51E5A1C12ECAD965AA1C6D5DC291C34B19` | Upstream source, unchanged |

## Fixes

None yet. Config fixes come first; code fixes go on the fork's `fixes` branch, one per commit, each with problem,
root cause (file + line), change and safety self-audit.
