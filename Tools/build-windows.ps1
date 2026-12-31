#Requires -Version 7.0
param(
    [string]$Editor = 'godot',
    [string]$Compiler = (Join-Path ${env:ProgramFiles(x86)} 'Inno Setup 6\ISCC.exe'),
    [switch]$PortableOnly
)
$ErrorActionPreference = 'Stop'
Set-Location "$PSScriptRoot/.."
$version = (Select-String '^config/version="(\d+\.\d+(?:\.\d+)?)"' Game/project.godot).Matches[0].Groups[1].Value
$fileVersion = if (([version]$version).Build -lt 0) { "$version.0.0" } else { "$version.0" }
$dist = (New-Item -ItemType Directory -Force dist).FullName
# .NET Framework is part of Windows 10/11. AnyCPU runs natively on both targets.
$encoder = Join-Path $PWD 'Windows/Skyward-Encoder.exe'
& "$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319\csc.exe" /nologo /optimize+ /target:exe /platform:anycpu "/out:$encoder" "$PSScriptRoot\ReplayEncoder.cs"
if ($LASTEXITCODE -ne 0) { throw 'Video encoder compilation failed' }
function Invoke-GodotBuild {
    param([string]$Step, [string[]]$Options)
    $log = "$dist/$Step.log"
    & $Editor --headless --path Game @Options *> $log
    if ($LASTEXITCODE -ne 0 -or (Select-String '^(SCRIPT )?ERROR:' $log)) {
        Get-Content $log
        throw "Godot $Step failed"
    }
    Write-Host "$Step passed"
}
Invoke-GodotBuild 'import' @('--import')
foreach ($suite in 'qa','scenery_qa','runway_qa','reel_qa','pov_qa','home_qa','bay_qa','duel_qa','dogfight_qa','missile_tone_qa','pursuit_qa','flight_deck_qa','hotas_qa') {
    Invoke-GodotBuild $suite @('--script', "$PSScriptRoot/$suite.gd", '--', '--test')
}
Invoke-GodotBuild 'j16_ocean_qa' @('--script', "$PSScriptRoot/j16_ocean_qa.gd", '--', '--test', '--j16-ocean')
Invoke-GodotBuild 'f18_qa' @('--script', "$PSScriptRoot/f18_qa.gd", '--', '--test', '--f18-preview')
Invoke-GodotBuild 'f14_qa' @('--script', "$PSScriptRoot/f14_qa.gd", '--', '--test', '--f14-preview')
Invoke-GodotBuild 'raptor_lightning_qa' @('--script', "$PSScriptRoot/raptor_lightning_qa.gd", '--', '--test', '--f35-preview')

Invoke-GodotBuild 'steam_qa' @('--script', "$PSScriptRoot/steam_qa.gd", '--', '--test', '--steam-qa')

foreach ($arch in 'x64','ARM64') {
    $out = (New-Item -ItemType Directory -Force "$dist/$arch").FullName
    $exe = "$out/Skyward-II.exe"
    if (Test-Path $exe) { Remove-Item -LiteralPath $exe }
    Invoke-GodotBuild $arch @('--export-release', "Windows $arch", $exe)
    $reader = [IO.BinaryReader]::new([IO.File]::OpenRead($exe))
    try {
        $reader.BaseStream.Position = 0x3c
        $reader.BaseStream.Position = $reader.ReadInt32() + 4
        $expected = if ($arch -eq 'x64') { 0x8664 } else { 0xaa64 }
        if ($reader.ReadUInt16() -ne $expected) { throw "Wrong CPU type for $arch" }
    } finally { $reader.Dispose() }
    if ((Get-Item $exe).VersionInfo.FileVersion -ne $fileVersion) {
        throw "Check the version in Game/export_presets.cfg"
    }
    $files = @($exe)
    foreach ($file in 'Skyward-Encoder.exe','GODOT-LICENSE.txt','GODOT-COPYRIGHT.txt','OFL-NotoSansSC.txt','飞行指南.md') {
        Copy-Item -LiteralPath "Windows/$file" -Destination $out
        $files += "$out/$file"
    }
    Compress-Archive -LiteralPath $files -DestinationPath "$dist/Skyward-Windows-$arch.zip" -Force
}
if (!$PortableOnly) {
    & $Compiler "/DVersion=$version" "/DFileVersion=$fileVersion" Windows/Setup/Skyward.iss
    if ($LASTEXITCODE -ne 0) { throw 'Installer compilation failed' }
}
