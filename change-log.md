## The Journey

This started as a dead-simple install script — four lines that created a `.bin` directory, copied a batch file, and imported a `.reg`. Getting it to actually work reliably turned out to be more involved than expected.

### Batch → PowerShell

The original implementation used a `.bat` file (`lock-bde.bat`) as the script invoked by the context menu entry. The batch file itself worked fine when called directly from the command line with a drive argument, but the context menu invocation was failing silently — the window would flash and disappear with no output.

Rather than chase down the batch invocation chain, the decision was made to convert to a `.ps1` script entirely. This also made the logging story cleaner and kept the whole toolchain in PowerShell.

### The `%USERPROFILE%` Expansion Problem

The user-specific `.reg` file used `%USERPROFILE%` in the command value to point to `~\.bin\lock-bde.ps1`. In a `.reg` file, environment variables are stored literally and are supposed to expand at runtime — but in practice, when Explorer invokes the command, `%USERPROFILE%` was not expanding correctly, causing the script to silently fail to launch.

The fix was to stop relying on runtime expansion entirely. The install script now overwrites the command value immediately after importing the `.reg`, using `Set-ItemProperty` to write the fully resolved literal path for the current user.

### Elevation and the Wrong `HKCU`

The user-only install path writes to `HKCU` — but if `install.ps1` is run from an elevated shell, `HKCU` maps to the Administrator's profile rather than the actual user's. This caused the registry entry to land in the wrong hive, making it invisible to the actual user's Explorer session.

The fix was to invoke `reg.exe` via `Start-Process` with `-Verb Open` (no elevation) rather than letting it inherit the elevated context of the parent shell. `Resolve-Path` is also used to pass an absolute path to `reg.exe` since relative paths don't work when launched this way.

### Uninstaller False Positives

The uninstaller was incorrectly detecting the `HKCU` registry entry as present even when it wasn't. The culprit was `| Out-Null` being used to suppress `reg query` output — piping to `Out-Null` spawns a second pipeline step which resets `$LASTEXITCODE`, so the exit code being read was always `0` regardless of whether the key existed. Fixed by redirecting stdout to `$null` directly (`1>$null`) instead of piping.
