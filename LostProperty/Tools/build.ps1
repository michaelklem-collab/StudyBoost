# Builds the game and opens it. Run it by double-clicking "BUILD GAME.bat".
# If something goes wrong it writes one short report to send back, instead of thousands of lines.
param(
    [string]$EngineFolder = '',   # only needed if Unreal can't be found
    [switch]$NoOpen               # don't open anything afterwards
)
$ErrorActionPreference = 'Continue'
$Game = Split-Path -Parent $PSScriptRoot
$Project = Join-Path $Game 'LostProperty.uproject'
$Report = Join-Path $Game 'SEND THIS BACK.txt'
$Wanted = '5.8', '5.7', '5.6'

function Find-Engine {
    if ($EngineFolder) { return $EngineFolder }
    foreach ($Version in $Wanted) {
        $Places = @()
        $Key = Get-ItemProperty -Path "HKLM:\SOFTWARE\EpicGames\Unreal Engine\$Version" -ErrorAction SilentlyContinue
        if ($Key) { $Places += $Key.InstalledDirectory }
        $List = Join-Path "$env:ProgramData" 'Epic/UnrealEngineLauncher/LauncherInstalled.dat'
        if (Test-Path $List) {
            $Places += (Get-Content $List -Raw | ConvertFrom-Json).InstallationList | Where-Object { $_.AppName -eq "UE_$Version" } | ForEach-Object { $_.InstallLocation }
        }
        $Places += "C:\Program Files\Epic Games\UE_$Version"
        foreach ($Place in $Places) {
            if ($Place -and (Test-Path "$Place/Engine/Build/BatchFiles/Build.bat" -ErrorAction SilentlyContinue)) { return $Place }
        }
    }
    return $null
}

# Every Microsoft C++ compiler on this PC, such as 14.44.35207
function Find-Compilers {
    $Finder = Join-Path "${env:ProgramFiles(x86)}" 'Microsoft Visual Studio/Installer/vswhere.exe'
    if (-not (Test-Path $Finder)) { return @() }
    $Found = @()
    foreach ($Folder in @(& $Finder -all -prerelease -products '*' -property installationPath)) {
        $Tools = Join-Path $Folder 'VC/Tools/MSVC'
        if (Test-Path $Tools) { $Found += Get-ChildItem $Tools -Directory | ForEach-Object { $_.Name } }
    }
    return $Found
}

function Stop-With([string[]]$Lines) {
    Write-Host ''
    $Lines | ForEach-Object { Write-Host $_ -ForegroundColor Yellow }
    exit 1
}

Write-Host 'LOST PROPERTY' -ForegroundColor Cyan

$Engine = Find-Engine
if (-not $Engine) {
    Stop-With 'I could not find Unreal Engine 5.8.', 'Install it from the Epic Games Launcher: Unreal Engine > Library > the yellow +.', 'Then double-click BUILD GAME again.'
}
Write-Host "Unreal:   $Engine"

$Compilers = @(Find-Compilers)
Write-Host "Compiler: $(if ($Compilers.Count) { $Compilers -join ', ' } else { 'none found' })"
if (-not $Compilers.Count) {
    Stop-With 'The C++ compiler is missing, so nothing can be built yet.', '1. Open "Visual Studio Installer" from the Start menu.', '2. Click Modify.', '3. Tick "Desktop development with C++" and "Game development with C++".', '4. Click Modify at the bottom right and wait for it to finish.', '5. Double-click BUILD GAME again.'
}
$HasTested = @($Compilers | Where-Object { $_ -match '^14\.(44|50)\.' }).Count -gt 0
$HasNewer = @($Compilers | Where-Object { $_ -match '^14\.(\d+)\.' -and [int]$Matches[1] -gt 50 }).Count -gt 0
if ($HasNewer -and -not $HasTested) {
    Write-Host 'Note: this compiler is newer than the ones Unreal prefers. Trying anyway.' -ForegroundColor Yellow
}

if (Get-Process -Name 'UnrealEditor' -ErrorAction SilentlyContinue) {
    Stop-With 'Unreal is open. Close it, then double-click BUILD GAME again.'
}

Write-Host ''
Write-Host 'Building. The first time takes several minutes. Leave this window open.' -ForegroundColor Cyan
$Build = Join-Path $Engine 'Engine/Build/BatchFiles/Build.bat'
$Output = New-Object System.Collections.Generic.List[string]
& $Build LostPropertyEditor Win64 Development "-Project=$Project" -WaitMutex 2>&1 | ForEach-Object {
    $Line = "$_"
    $Output.Add($Line)
    Write-Host $Line
}
$Code = $LASTEXITCODE

if ($Code -eq 0) {
    Remove-Item $Report -ErrorAction SilentlyContinue
    Write-Host ''
    Write-Host 'It built. Opening Unreal. When it has loaded, press the green Play button at the top.' -ForegroundColor Green
    if (-not $NoOpen) { Start-Process $Project }
    exit 0
}

$Problems = @($Output | Where-Object { $_ -match '(?i)\berror\b|fatal|unable to|could not|not installed|missing' } | Select-Object -Unique)
$Text = @("Unreal: $Engine", "Compilers: $($Compilers -join ', ')", "Exit code: $Code", '', "--- Problems ($($Problems.Count)) ---") +
    @($Problems | Select-Object -First 150) + @('', '--- Last lines ---') + @($Output | Select-Object -Last 60)
# Leave out the name of the person whose PC this is.
if ($env:USERPROFILE) { $Text = $Text | ForEach-Object { $_.Replace($env:USERPROFILE, '%USERPROFILE%') } }
$Text | Set-Content -Path $Report -Encoding UTF8

Write-Host ''
Write-Host 'It did not build.' -ForegroundColor Yellow
# Reported by others when Unreal 5.8's own files meet a compiler that is too new for them.
if ($HasNewer -and -not $HasTested -and ("$Problems" -match 'hash_map|StaticAssertCompleteType|IsContiguousContainer')) {
    Write-Host 'The compiler looks too new for this version of Unreal. Open "Visual Studio Installer", click Modify, then Individual components,' -ForegroundColor Yellow
    Write-Host 'search for 14.50 (or 14.44), tick the "x64/x86 build tools" one, click Modify, and try again.' -ForegroundColor Yellow
}
Write-Host 'The report has opened in Notepad, and has been copied. Paste it into the chat with Ctrl+V.' -ForegroundColor Yellow
if (-not $NoOpen) {
    ($Text -join "`r`n") | Set-Clipboard
    Start-Process notepad.exe "`"$Report`""
}
exit $Code
