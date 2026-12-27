# install.ps1 - one-line PowerShell installer for the vidi CLI.
#
#   irm https://vidichain.com/vidi-cli/install.ps1 | iex
#
# Downloads the vidi-cli release file from the pinned raw.githubusercontent
# main face (the same source of truth as the bash one-liner), verifies it
# against the sibling vidi-cli.sha256 manifest (fail-closed: a missing
# manifest or a byte mismatch refuses the install), installs it as
# ~/.local/bin/vidi plus a vidi.cmd shell for cmd.exe / PowerShell (an
# extensionless bash script alone would fall through to file association
# and pop a new console window), adds ~/.local/bin to the user PATH with a
# reversible trace, and smoke-tests `vidi version`.
#
# Uninstall is the CLI's own face: `vidi uninstall` (data kept) or
# `vidi uninstall --purge` (full wipe, asks to confirm).

$ErrorActionPreference = 'Stop'

$SrcUrl    = 'https://raw.githubusercontent.com/vidichain/vidi-cli/main/vidi-cli'
$SumUrl    = 'https://raw.githubusercontent.com/vidichain/vidi-cli/main/vidi-cli.sha256'
$BinDir    = Join-Path $HOME '.local\bin'
$ScriptPath= Join-Path $BinDir 'vidi'
$CmdPath   = Join-Path $BinDir 'vidi.cmd'
$StateDir  = Join-Path $HOME '.vidi'
$PathLog   = Join-Path $StateDir 'path-changes.log'

function Say($m)  { Write-Host "install.ps1: $m" }
function Die($m)  { Write-Error "install.ps1: $m"; exit 1 }

function Fetch([string]$url, [string]$out) {
    $dir = Split-Path -Parent $out
    if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Force $dir | Out-Null }
    Invoke-WebRequest -UseBasicParsing -Uri $url -OutFile $out
    if (-not (Test-Path $out)) { Die "download produced nothing: $url" }
}

# ---- bash must exist: the vidi body IS a bash script -------------------
if (-not (Get-Command bash -ErrorAction SilentlyContinue)) {
    Die "bash not found - install Git for Windows (https://git-scm.com) first; vidi is a bash script and needs it on PATH"
}

# ---- download the release file + its verification manifest --------------
New-Item -ItemType Directory -Force $BinDir | Out-Null
$stage     = Join-Path $BinDir '.vidi-cli.stage'
$stageFile = Join-Path $stage 'vidi-cli'
$stageSum  = Join-Path $stage 'vidi-cli.sha256'
if (Test-Path $stage) { Remove-Item -Recurse -Force $stage }
New-Item -ItemType Directory -Force $stage | Out-Null
Say "downloading vidi-cli + vidi-cli.sha256 from $SrcUrl"
Fetch $SrcUrl $stageFile
Fetch $SumUrl $stageSum

# ---- fail-closed checksum gate -----------------------------------------
$want = (Get-Content $stageSum -TotalCount 1).Trim() -split '\s+' | Select-Object -First 1
$have = (Get-FileHash -Algorithm SHA256 $stageFile).Hash.ToLower()
if ($have -ne $want.ToLower()) {
    Die "checksum mismatch: manifest $want vs downloaded $have - refusing the install (tamper guard)"
}
Say "sha256 OK against the published manifest ($($have.Substring(0,16)))"

# ---- install the script + the Windows console shell ---------------------
Move-Item -Force $stageFile $ScriptPath
# Bulletproof shell template (entry-proven on cmd/PowerShell/Git Bash):
# %~dp0 derives the script from the shell's own directory, the bash probe
# is an existence chain with NO pipes (a `where bash` pipe inside cmd
# cannot see the parent's set variables and always fell to the WSL
# branch), Git Bash is called by absolute path with a forward-slash
# script argument, WSL (/mnt/c) is the fallback, and no-bash fails
# closed with guidance.
@"
@echo off
setlocal
set "SCRIPT=%~dp0vidi"
set "SCRIPT=%SCRIPT:\=/%"
set "BASH_EXE="
if exist "C:\Program Files\Git\usr\bin\bash.exe" set "BASH_EXE=C:\Program Files\Git\usr\bin\bash.exe"
if not defined BASH_EXE if exist "C:\Program Files\Git\bin\bash.exe" set "BASH_EXE=C:\Program Files\Git\bin\bash.exe"
if not defined BASH_EXE if exist "%ProgramFiles%\Git\usr\bin\bash.exe" set "BASH_EXE=%ProgramFiles%\Git\usr\bin\bash.exe"
if not defined BASH_EXE if exist "%LOCALAPPDATA%\Programs\Git\usr\bin\bash.exe" set "BASH_EXE=%LOCALAPPDATA%\Programs\Git\usr\bin\bash.exe"
if defined BASH_EXE (
  "%BASH_EXE%" "%SCRIPT%" %*
  exit /b %ERRORLEVEL%
)
where wsl >nul 2>nul
if not errorlevel 1 (
  set "WSLPATH=%SCRIPT:C:/=/mnt/c/%"
  wsl -e bash "%WSLPATH%" %*
  exit /b %ERRORLEVEL%
)
echo vidi: no bash found - install Git Bash, then re-run install
exit /b 1
"@ | Set-Content -Path $CmdPath -Encoding ascii
Say "installed $ScriptPath"
Say "installed $CmdPath (cmd.exe / PowerShell inline shell; Git Bash absolute-path probe, WSL fallback)"

# ---- user PATH (traceable, reversible) ----------------------------------
$userPath = [Environment]::GetEnvironmentVariable('Path', 'User')
if (-not $userPath) { $userPath = '' }
$binWin = (Resolve-Path $BinDir).Path
if (($userPath -split ';') -notcontains $binWin) {
    if (-not (Test-Path $StateDir)) { New-Item -ItemType Directory -Force $StateDir | Out-Null }
    Add-Content -Path $PathLog -Value "---`nadd $binWin`nprevious-user-path:`n$userPath"
    [Environment]::SetEnvironmentVariable('Path', ($userPath.TrimEnd(';') + ';' + $binWin).Trim(';'), 'User')
    Say "user PATH extended with $binWin (previous PATH recorded in $PathLog - restore = paste it back)"
    $env:Path = $binWin + ';' + $env:Path
}

# ---- smoke ---------------------------------------------------------------
$ver = & $CmdPath version
if (-not $ver) { Die "smoke failed: the installed vidi did not answer version" }
Say "smoke OK: $ver"
Say "install OK - 'vidi <verb>' now works in cmd.exe, PowerShell and Git Bash (new shells pick up the PATH change automatically)"
Say "state dir $StateDir - uninstall: vidi uninstall (data kept) / vidi uninstall --purge (full wipe)"
