# Builds the game and opens it. Run it by double-clicking "BUILD GAME.bat".
# If something goes wrong it writes one short report to send back, instead of thousands of lines.
param(
    [string]$EngineFolder = '',   # only needed if Unreal can't be found
    [switch]$NoOpen               # don't open anything afterwards
)
$ErrorActionPreference = 'Continue'
$Game = Split-Path -Parent $PSScriptRoot
$Project = Join-Path $Game 'FlightFromHell.uproject'
$Report = Join-Path $Game 'SEND THIS BACK.txt'
$Oldest = [version]'5.6'

# The newest Unreal on this PC that is recent enough, or nothing
function Find-Engine {
    if ($EngineFolder) { return $EngineFolder }
    $Places = @()
    foreach ($Key in @(Get-ChildItem 'HKLM:\SOFTWARE\EpicGames\Unreal Engine' -ErrorAction SilentlyContinue)) {
        $Places += [string](Get-ItemProperty $Key.PSPath -ErrorAction SilentlyContinue).InstalledDirectory
    }
    $List = "$env:ProgramData/Epic/UnrealEngineLauncher/LauncherInstalled.dat"
    if (Test-Path $List) {
        $Places += @((Get-Content $List -Raw | ConvertFrom-Json).InstallationList | Where-Object { $_.AppName -like 'UE_*' } | ForEach-Object { $_.InstallLocation })
    }
    $Places += @(Get-ChildItem "$env:ProgramFiles/Epic Games" -Directory -Filter 'UE_*' -ErrorAction SilentlyContinue | ForEach-Object { $_.FullName })
    return $Places | Where-Object { $_ -and (Get-EngineVersion $_) -ge $Oldest } | Sort-Object { Get-EngineVersion $_ } -Descending | Select-Object -First 1
}

# 5.9, say. Unreal keeps its own version in this file.
function Get-EngineVersion([string]$Folder) {
    $File = "$Folder/Engine/Build/Build.version"
    if (-not (Test-Path $File -ErrorAction SilentlyContinue) -or -not (Test-Path "$Folder/Engine/Build/BatchFiles/Build.bat")) { return [version]'0.0' }
    $Numbers = Get-Content $File -Raw | ConvertFrom-Json
    return [version]"$($Numbers.MajorVersion).$($Numbers.MinorVersion)"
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
    Stop-With 'I could not find Unreal Engine (5.6 or newer).', 'Install it from the Epic Games Launcher: Unreal Engine > Library > the yellow +.', 'Then double-click BUILD GAME again.'
}
$Version = Get-EngineVersion $Engine
Write-Host "Unreal:   $Version in $Engine"
# Windows opens the project with whichever Unreal is named in this file, so make it the one that builds it.
$Before = [System.IO.File]::ReadAllText($Project)
$After = $Before -replace '("EngineAssociation":\s*")[^"]*"', "`${1}$Version`""
if ($After -ne $Before) { [System.IO.File]::WriteAllText($Project, $After) }

$Compilers = @(Find-Compilers)
Write-Host "Compiler: $(if ($Compilers.Count) { $Compilers -join ', ' } else { 'none found' })"
if (-not $Compilers.Count) {
    Stop-With 'The C++ compiler is missing, so nothing can be built yet.', '1. Open "Visual Studio Installer" from the Start menu.', '2. Click Modify.', '3. Tick "Desktop development with C++" and "Game development with C++".', '4. Click Modify at the bottom right and wait for it to finish.', '5. Double-click BUILD GAME again.'
}
# Unreal lists the compilers it was tested with. Without the list, these are the ones 5.8 is said to prefer.
$Prefers = @('14.44', '14.50')
$SdkFile = "$Engine/Engine/Config/Windows/Windows_SDK.json"
if ((Test-Path $SdkFile) -and (Get-Content $SdkFile -Raw) -match '"PreferredVisualCppVersions"\s*:\s*\[([^\]]*)\]') {
    $Listed = @([regex]::Matches($Matches[1], '14\.\d+') | ForEach-Object { $_.Value } | Select-Object -Unique)
    if ($Listed.Count) { $Prefers = $Listed }
}
$HasTested = @($Compilers | Where-Object { $Prefers -contains ($_ -replace '^(\d+\.\d+).*$', '$1') }).Count -gt 0
if (-not $HasTested) {
    Write-Host "Note: this Unreal prefers compiler $($Prefers -join ' or '). Trying with yours anyway." -ForegroundColor Yellow
}

if (Get-Process -Name 'UnrealEditor' -ErrorAction SilentlyContinue) {
    Stop-With 'Unreal is open. Close it, then double-click BUILD GAME again.'
}

Write-Host ''
Write-Host 'Building. The first time takes several minutes. Leave this window open.' -ForegroundColor Cyan
$Build = Join-Path $Engine 'Engine/Build/BatchFiles/Build.bat'
$Output = New-Object System.Collections.Generic.List[string]
& $Build FlightFromHellEditor Win64 Development "-Project=$Project" -WaitMutex 2>&1 | ForEach-Object {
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
$Text = @("Unreal: $Version in $Engine", "Compilers: $($Compilers -join ', ') (this Unreal prefers $($Prefers -join ', '))", "Exit code: $Code", '', "--- Problems ($($Problems.Count)) ---") +
    @($Problems | Select-Object -First 150) + @('', '--- Last lines ---') + @($Output | Select-Object -Last 60)
# Leave out the name of the person whose PC this is.
if ($env:USERPROFILE) { $Text = $Text | ForEach-Object { $_.Replace($env:USERPROFILE, '%USERPROFILE%') } }
$Text | Set-Content -Path $Report -Encoding UTF8

Write-Host ''
Write-Host 'It did not build.' -ForegroundColor Yellow
# Reported by others when Unreal's own files (5.8, at least) meet a compiler that is too new for them.
if (-not $HasTested -and ("$Problems" -match 'hash_map|StaticAssertCompleteType|IsContiguousContainer')) {
    Write-Host 'This compiler does not seem to suit this version of Unreal. Open "Visual Studio Installer", click Modify, then Individual components,' -ForegroundColor Yellow
    Write-Host "search for $($Prefers -join ' or '), tick the `"x64/x86 build tools`" one, click Modify, and try again." -ForegroundColor Yellow
}
Write-Host 'The report has opened in Notepad, and has been copied. Paste it into the chat with Ctrl+V.' -ForegroundColor Yellow
if (-not $NoOpen) {
    ($Text -join "`r`n") | Set-Clipboard
    Start-Process notepad.exe "`"$Report`""
}
exit $Code
