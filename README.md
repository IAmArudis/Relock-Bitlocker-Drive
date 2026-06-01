# Relock BitLocker Drive

Adds a **Lock Drive** option to the right-click context menu for BitLocker-encrypted volumes in Windows 11.

Originally based on a tutorial by [Shawn Brink @ ElevenForum](https://www.elevenforum.com/t/add-lock-drive-with-bitlocker-context-menu-in-windows-11.2746/).

---

## Files

| File | Description |
|---|---|
| `lock-bde.ps1` | Locks the target drive via `manage-bde` |
| `install.ps1` | Installs the script and context menu entry |
| `uninstall.ps1` | Detects and removes all artifacts |
| `Add_Lock_Drive_to_context_menu_system.reg` | Registry entries for system-wide install |
| `Add_Lock_Drive_to_context_menu_user.reg` | Registry entries for user-only install |

---

## Requirements

- Windows 11
- PowerShell 5.1+
- BitLocker tools present (`manage-bde` available)

---

## Installation

Run `install.ps1` from the `src` directory:

```powershell
.\install.ps1
```

You will be prompted to choose an install type:

**Option 1 — System-wide**
- Copies `lock-bde.ps1` to `C:\Windows\System32\`
- Imports registry entries into `HKCR` (visible to all users)
- Requires elevation — run as Administrator

**Option 2 — User-only**
- Copies `lock-bde.ps1` to `%USERPROFILE%\.bin\`
- Imports registry entries into `HKCU` (visible to current user only)
- Does not require elevation

After installation, right-click any unlocked BitLocker-encrypted drive (except `C:`) and select **Lock Drive**.

---

## Uninstallation

```powershell
.\uninstall.ps1
```

The uninstaller checks all four possible artifact locations independently — both file destinations and both registry hives — and removes everything it finds. It will warn if artifacts from multiple install types are detected (sloppy install) and clean them all up regardless.

Elevation is only required if system-wide artifacts are detected.

---

## Logging

`lock-bde.ps1` writes a rolling daily log to `%TEMP%\lock-bde\lock-bde_<date>.log`. Check here if the context menu entry appears but the drive isn't locking.  This isn't needed for core functionality, but was quite useful for helping diagnose the issues I ran into.

---

