Clear-Host

# Safely remove built-in aliases so reloading ($PROFILE) never throws errors
Remove-Item alias:\ls -Force -ErrorAction SilentlyContinue
Remove-Item alias:\cd -Force -ErrorAction SilentlyContinue

# Linux-like shell ergonomics (PSReadLine)
if (Get-Module -ListAvailable -Name PSReadLine) {
    Set-PSReadLineKeyHandler -Key Tab -Function MenuComplete
    Set-PSReadLineKeyHandler -Key Ctrl+d -Function DeleteCharOrExit
    try {
        Set-PSReadLineOption -PredictionSource History -ErrorAction Stop
    } catch { }
}

$hasLsd = [bool](Get-Command lsd -ErrorAction SilentlyContinue)

function ls { Clear-Host; if ($hasLsd) { lsd --icon never --group-dirs first @args } else { Get-ChildItem @args } }
function l  { Clear-Host; if ($hasLsd) { lsd --icon never -a -h --group-dirs first @args } else { Get-ChildItem -Force @args } }
function ll { Clear-Host; if ($hasLsd) { lsd --icon never -ahl --group-dirs first @args } else { Get-ChildItem -Force @args } }
function lt { Clear-Host; if ($hasLsd) { lsd --icon never -ahltr @args } else { Get-ChildItem -Force | Sort-Object LastWriteTime } }

$identity  = [Security.Principal.WindowsIdentity]::GetCurrent()
$principal = New-Object Security.Principal.WindowsPrincipal $identity
$isAdmin   = $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)

function prompt {
    if ($isAdmin) {
        "[" + (Get-Location) + "] # "
    } else {
        "[" + (Get-Location) + "] $ "
    }
}

Remove-Variable identity, principal

$Host.UI.RawUI.WindowTitle = "PowerShell {0}" -f $PSVersionTable.PSVersion.ToString()
if ($isAdmin) {
    $Host.UI.RawUI.WindowTitle += " [ADMIN]"
}

# Utilities
Set-Alias -Name env -Value Get-Variable
Set-Alias -Name n -Value notepad
Set-Alias -Name grep -Value Select-String
Set-Alias -Name wc -Value Measure-Object
Set-Alias -Name less -Value more

function which($name) {
    Get-Command $name -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Definition
}

# Scoop & Winget package management
function cl { scoop list }
function cs { scoop search @args }
function up {
    scoop update *
    scoop cleanup * --cache
    if (Get-Command winget -ErrorAction SilentlyContinue) {
        winget upgrade --all --accept-source-agreements --accept-package-agreements
    }
}

# Navigation shortcuts
function _go($target) {
    if (Test-Path $target) {
        Clear-Host
        Set-Location $target
        if ($hasLsd) { lsd --group-dirs first -a --icon never } else { Get-ChildItem -Force }
    } else {
        Write-Host "Path not found: $target" -ForegroundColor Yellow
    }
}

function d   { _go "$HOME\Downloads" }
function v   { _go "$HOME\Videos" }
function s   { _go "$HOME\software" }
function doc { _go "$HOME\Desktop\doc" }
function ..  { _go ".." }
function /   { Clear-Host; Set-Location \; Get-ChildItem }

function cd {
    param([string]$path)
    if ([string]::IsNullOrWhiteSpace($path)) {
        _go $HOME
    } else {
        _go $path
    }
}

function p {
    if (-not (Test-Path $PROFILE)) { New-Item -Path $PROFILE -ItemType File -Force | Out-Null }
    notepad $PROFILE
}

# System & network helpers
function path { $env:PATH -split ';' }
function ip { (Invoke-WebRequest -Uri "https://icanhazip.com" -UseBasicParsing).Content.Trim() }
function cron { Start-Process taskschd.msc -Verb RunAs }

function admin {
    $shell = if (Get-Command pwsh -ErrorAction SilentlyContinue) { "pwsh" } else { "powershell" }
    if ($args.Count -gt 0) {
        Start-Process $shell -Verb RunAs -ArgumentList "-NoExit -Command $($args -join ' ')"
    } else {
        Start-Process $shell -Verb RunAs
    }
}
Set-Alias -Name su -Value admin
Set-Alias -Name sudo -Value admin

function scan($file) {
    $resolved = Resolve-Path $file -ErrorAction SilentlyContinue
    if (-not $resolved) { Write-Host "File not found: $file" -ForegroundColor Red; return }
    $defender = "$env:ProgramFiles\Windows Defender\MpCmdRun.exe"
    Start-Process $defender -ArgumentList "-Scan -ScanType 3 -File `"$($resolved.Path)`"" -NoNewWindow -Wait
}

function luna { curl.exe -s "https://wttr.in/Moon" }
function tiempo {
    $city = ($args -join '+')
    curl.exe -s "https://wttr.in/${city}?F"
}
function tareas { Clear-Host; Get-ScheduledTask }
function service { Clear-Host; Get-Service @args }
function df { Get-Volume }
