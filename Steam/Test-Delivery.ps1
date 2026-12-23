#Requires -Version 7.0
param([Parameter(Mandatory)][string]$Root)
$ErrorActionPreference='Stop'
$Root=(Resolve-Path -LiteralPath $Root).Path
$required=@('Skyward-II.exe','Skyward-II.pck','Skyward-Encoder.exe','GODOT-COPYRIGHT.txt','GODOT-LICENSE.txt','Guide.md','OFL-NotoSansSC.txt')
$hashes=Get-Content -LiteralPath "$Root/SHA256SUMS.txt"
if (@(Get-ChildItem -LiteralPath "$Root/content" -Force).Count -ne $required.Count -or $hashes.Count -ne $required.Count){throw 'Invalid file count'}
foreach ($name in $required){
    $hash=(Get-FileHash -LiteralPath "$Root/content/$name").Hash
    if("$hash  $name" -notin $hashes){throw "Checksum failed: $name"}
}
Add-Type -AssemblyName System.Drawing
function Test-SteamImage([string]$Path,[int]$Width,[int]$Height){
    $image=[Drawing.Image]::FromFile($Path)
    try {
        if($image.Width -ne $Width -or ($Height -gt 0 -and $image.Height -ne $Height)){throw "Incorrect size: $Path"}
    } finally { $image.Dispose() }
}
foreach($item in 'Capsules/Header_920x430.png','Capsules/Main_1232x706.png','Capsules/Small_462x174.png','Capsules/Vertical_748x896.png','Capsules/Background_1438x810.jpg','Library/Header_920x430.png','Library/Capsule_600x900.png','Library/Hero_3840x1240.png'){
    if($item -match '_(\d+)x(\d+)\.'){ Test-SteamImage "$Root/Store/$item" $Matches[1] $Matches[2] }
}
Test-SteamImage "$Root/Store/Library/Logo_1280.png" 1280 0
Test-SteamImage "$Root/Store/Library/AppIcon_184.jpg" 184 184
Test-SteamImage "$Root/Store/Library/Shortcut_256.png" 256 256
$shots=@(Get-ChildItem -LiteralPath "$Root/Store/Screenshots" -Filter '*.png')
if($shots.Count -lt 5){throw 'Need at least five gameplay images'}
foreach($shot in $shots){Test-SteamImage $shot.FullName 1920 1080}
if(!(Test-Path -LiteralPath "$Root/Store/SKYWARD-II-Gameplay-SC.mp4")){throw 'Missing gameplay trailer'}
Write-Host "Verified 7 game files, 11 artworks, $($shots.Count) screenshots and trailer presence."
