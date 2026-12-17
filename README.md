# Windows Desktop Deploy

Automated PowerShell setup script to deploy a fresh Windows workstation in minutes using **Scoop**, **Winget**, and a custom Unix-like **PowerShell profile**.

## Features

- **Zero-bloat package management:** Uses **Scoop** for portable CLI tools and desktop utilities, with optional **Winget** support for system-wide installers.
- **Multi-user aware:** Running `setup.ps1` as **Administrator** automatically installs Scoop apps globally (`--global`) for all Windows accounts on the machine. Running as a standard user installs everything cleanly under your user profile without requiring elevation.
- **Custom PowerShell Profile:** Configures `PSReadLine` (menu completion on `Tab`, `Ctrl+D` to exit, predictive history), custom prompt (`$` for user, `#` for Admin), `lsd` directory shortcuts, and system/network helpers.
- **Clean execution:** Downloads remote package lists to `$env:TEMP` and deletes temporary files upon completion.
- **Safe profile backups & error logging:** Automatically backs up any existing `$PROFILE` with a timestamp before overwriting, and logs any failed package installations to `setup-failed-packages.log` on the Desktop.

---

## Quick Start

### 1. Full Machine Setup (Scoop + Packages + Profile)

Open **PowerShell** (run as **Administrator** if you want apps installed globally for all Windows accounts) and execute:

```powershell
iwr -useb https://raw.githubusercontent.com/khonsaloh/windows-desktop-deploy/refs/heads/master/setup.ps1 | iex
```

### 2. Install or Update Only the PowerShell Profile

If you already have your apps installed and only want to pull the latest `Microsoft.PowerShell_profile.ps1`:

```powershell
iwr -useb https://raw.githubusercontent.com/khonsaloh/windows-desktop-deploy/refs/heads/master/install-profile.ps1 | iex
```

---

## Package Lists (`packages.txt` & `winget.txt`)

- **`packages.txt`**: Main list of packages installed via **Scoop** (automatically enables the `extras` bucket).
- **`winget.txt`** *(optional)*: Additional desktop applications installed via **Winget** using exact package IDs (e.g., `VideoLAN.VLC`).

### File Format

Both files support `#` comments (full-line or inline) and optional descriptions separated by a comma:

```text
# Browsers & Security
brave, Chromium-based browser with built-in ad blocker
firefox, Open-source web browser
gpg4win, Kleopatra and GnuPG suite for PGP encryption

# Media & Productivity
blender, 3D modeling and rendering suite # Heavy download
mpv, Lightweight media player
libreoffice, Complete office suite
```

---

## PowerShell Profile Shortcuts & Aliases

Once `Microsoft.PowerShell_profile.ps1` is active, the following commands are available:

### Package Maintenance
| Command | Action |
| :--- | :--- |
| `up` | Updates all **Scoop** apps, cleans old versions/cache, and upgrades **Winget** packages |
| `cl` | Lists installed Scoop packages (`scoop list`) |
| `cs <query>` | Searches available Scoop packages (`scoop search`) |

### Navigation & Listing (`lsd` with `Get-ChildItem` fallback)
| Command | Action |
| :--- | :--- |
| `ls` / `l` / `ll` / `lt` | Clears screen and lists files grouped by directories (`lt` sorts by modification time) |
| `cd [path]` | Navigates to `[path]` (or `$HOME` if empty), clears screen, and lists contents |
| `..` | Moves up one directory and lists contents |
| `d` / `v` / `doc` / `s` | Quick jump to `Downloads`, `Videos`, `Desktop\doc`, or `~/software` |
| `p` | Opens `$PROFILE` in Notepad |

### System & Network Utilities
| Command | Action |
| :--- | :--- |
| `sudo` / `su` / `admin` | Opens an elevated PowerShell session (or runs a command as Administrator) |
| `which <cmd>` | Shows the full executable path of a command |
| `path` | Prints each `$env:PATH` entry on a new line |
| `ip` | Fetches your public IP address |
| `scan <file>` | Scans a specific file using Windows Defender (`MpCmdRun.exe`) |
| `tiempo [city]` | Displays weather forecast in terminal via `wttr.in` |
| `luna` | Displays current moon phase via `wttr.in` |
| `df` / `tareas` / `service` | Lists disk volumes, scheduled tasks, or Windows services |

---

## Repository Structure

- `setup.ps1` — Main bootstrap installer for Scoop, Winget, and the PowerShell profile.
- `install-profile.ps1` — Standalone script to install or update `$PROFILE` with automatic backup.
- `Microsoft.PowerShell_profile.ps1` — Custom PowerShell profile configuration.
- `packages.txt` — Default list of Scoop packages with descriptions.
