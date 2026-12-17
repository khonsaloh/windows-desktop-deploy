# Script to setup a new Windows machine (Scoop + Winget)
$scoop_packages_url  = 'https://raw.githubusercontent.com/khonsaloh/windows-desktop-deploy/refs/heads/master/packages.txt'
$winget_packages_url = 'https://raw.githubusercontent.com/khonsaloh/windows-desktop-deploy/refs/heads/master/winget.txt'
$profile_url         = 'https://raw.githubusercontent.com/khonsaloh/windows-desktop-deploy/refs/heads/master/Microsoft.PowerShell_profile.ps1'

$ScoopFile  = 'packages.txt'
$WingetFile = 'winget.txt'
$TempFiles  = New-Object System.Collections.Generic.List[string]
$FailedLog  = New-Object System.Collections.Generic.List[string]

function _cleanup_temp {
    foreach ($tmp in $TempFiles) {
        if (Test-Path -Path $tmp) {
            Remove-Item -Path $tmp -Force -ErrorAction SilentlyContinue
        }
    }
}

function _write_failed_log {
    if ($FailedLog.Count -gt 0) {
        $desktopPath = [Environment]::GetFolderPath("Desktop")
        if (-not (Test-Path -Path $desktopPath)) {
            $desktopPath = $env:USERPROFILE
        }
        $logPath = Join-Path -Path $desktopPath -ChildPath "setup-failed-packages.log"
        $header = "=== Failed packages ($(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')) ==="
        @($header) + $FailedLog | Out-File -FilePath $logPath -Encoding UTF8 -Append
        Write-Host "`nLog saved to: $logPath" -ForegroundColor Red
    }
}

function _exitscript($ExitReason) {
    _cleanup_temp
    _write_failed_log
    Write-Host "`n$ExitReason" -ForegroundColor Yellow
    cmd /c pause
    exit
}

function _is_administrator {
    $CurrentPrincipal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
    return $CurrentPrincipal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function _is_scoop_installed {
    return [bool](Get-Command scoop -ErrorAction SilentlyContinue)
}

function _install_scoop {
    Write-Host "Installing Scoop..." -ForegroundColor Cyan
    Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser -Force

    if (_is_administrator) {
        Invoke-Expression "& {$(Invoke-RestMethod get.scoop.sh)} -RunAsAdmin"
    }
    else {
        Invoke-RestMethod -Uri https://get.scoop.sh | Invoke-Expression
    }

    if (-not (_is_scoop_installed)) {
        _exitscript "Scoop installation failed."
    }

    # Add common buckets (git is needed for buckets)
    scoop install git
    scoop bucket add extras
}

function _parse_package_entries($fileName, $url) {
    $localPath = Join-Path -Path (Get-Location) -ChildPath $fileName
    $targetPath = $localPath

    if (-not (Test-Path -Path $localPath)) {
        $targetPath = Join-Path -Path $env:TEMP -ChildPath $fileName
        try {
            Invoke-WebRequest -Uri $url -OutFile $targetPath -UseBasicParsing -ErrorAction Stop
            $TempFiles.Add($targetPath)
        }
        catch {
            Write-Host "Skipping $fileName (could not download from $url)." -ForegroundColor DarkGray
            return @()
        }
    }

    $entries = @()
    foreach ($rawLine in (Get-Content -Path $targetPath)) {
        # Strip inline comments (# ...) and trim whitespace
        $cleanLine = ($rawLine -replace '\s*#.*$', '').Trim()
        if ($cleanLine -eq "") { continue }

        # Split by first comma: "package, description"
        $parts = $cleanLine -split ',', 2
        $pkgName = $parts[0].Trim()
        $pkgDesc = if ($parts.Count -gt 1) { $parts[1].Trim() } else { "" }

        if ($pkgName -ne "") {
            $entries += [PSCustomObject]@{
                Name        = $pkgName
                Description = $pkgDesc
            }
        }
    }
    return $entries
}

function _install_scoop_packages {
    $packages = _parse_package_entries $ScoopFile $scoop_packages_url
    if ($packages.Count -eq 0) {
        Write-Host "No Scoop packages to install." -ForegroundColor Yellow
        return
    }

    # Use --global if running as Administrator so all Windows accounts can use the apps
    $globalFlag = @()
    if (_is_administrator) {
        Write-Host "Running as Admin: installing Scoop apps globally for all users..." -ForegroundColor Cyan
        $globalFlag = @("--global")
    }

    $failed = New-Object System.Collections.Generic.List[string]
    foreach ($entry in $packages) {
        $label = if ($entry.Description) { "$($entry.Name) ($($entry.Description))" } else { $entry.Name }
        Write-Host "`n[Scoop] Installing $label..." -ForegroundColor Cyan
        scoop install @globalFlag $entry.Name
        if ($LASTEXITCODE -ne 0) {
            $failed.Add($entry.Name)
            $FailedLog.Add("[Scoop] $label")
        }
    }

    if ($failed.Count -gt 0) {
        Write-Host "`nFailed Scoop packages: $($failed -join ', ')" -ForegroundColor Red
    }
}

function _install_winget_packages {
    if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
        Write-Host "Winget not found, skipping desktop apps." -ForegroundColor Yellow
        return
    }

    $packages = _parse_package_entries $WingetFile $winget_packages_url
    if ($packages.Count -eq 0) {
        return
    }

    $failed = New-Object System.Collections.Generic.List[string]
    foreach ($entry in $packages) {
        $label = if ($entry.Description) { "$($entry.Name) ($($entry.Description))" } else { $entry.Name }
        Write-Host "`n[Winget] Installing $label..." -ForegroundColor Cyan
        winget install --id $entry.Name --exact --silent --accept-source-agreements --accept-package-agreements
        if ($LASTEXITCODE -ne 0) {
            $failed.Add($entry.Name)
            $FailedLog.Add("[Winget] $label")
        }
    }

    if ($failed.Count -gt 0) {
        Write-Host "`nFailed Winget packages: $($failed -join ', ')" -ForegroundColor Red
    }
}

function _install_profile {
    try {
        $profileDir = Split-Path -Path $PROFILE -Parent
        if (-not (Test-Path -Path $profileDir)) {
            New-Item -Path $profileDir -ItemType Directory -Force | Out-Null
        }

        if (Test-Path -Path $PROFILE -PathType Leaf) {
            $date = Get-Date -Format "yyyyMMdd-HHmmss"
            $backupPath = Join-Path -Path $profileDir -ChildPath "Microsoft.PowerShell_profile-$date.ps1"
            Copy-Item -Path $PROFILE -Destination $backupPath -Force
            Write-Host "Old profile backed up to [$backupPath]." -ForegroundColor DarkGray
        }

        Invoke-RestMethod -Uri $profile_url -OutFile $PROFILE -ErrorAction Stop
        Write-Host "The profile @ [$PROFILE] has been created." -ForegroundColor Green
    }
    catch {
        Write-Host "Failed to install PowerShell profile: $($_.Exception.Message)" -ForegroundColor Red
    }
}

function _run_script {
    if (-not (_is_scoop_installed)) {
        _install_scoop
    }

    _install_scoop_packages
    _install_winget_packages
    _install_profile

    _exitscript "Setup finished."
}

_run_script
