$profile_url = 'https://raw.githubusercontent.com/khonsaloh/windows-desktop-deploy/refs/heads/master/Microsoft.PowerShell_profile.ps1'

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
    Write-Host "The profile @ [$PROFILE] has been updated." -ForegroundColor Green
    . $PROFILE
}
catch {
    Write-Host "Failed to update PowerShell profile: $($_.Exception.Message)" -ForegroundColor Red
}
