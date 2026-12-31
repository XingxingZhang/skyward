#Requires -Version 7.0
[CmdletBinding()]
param(
    [string]$Editor='godot',
    [string]$Destination='dist/Steam',
    [switch]$SkipTests
)
$ErrorActionPreference='Stop'
Set-Location "$PSScriptRoot/.."
$root=(New-Item -ItemType Directory -Force -Path $Destination).FullName
$logs=(New-Item -ItemType Directory -Force -Path dist/SteamQA).FullName
$content=Join-Path $root 'content'
if(Test-Path -LiteralPath $content){throw 'Use a fresh destination to prevent mixing builds.'}
New-Item -ItemType Directory -Path $content | Out-Null

function Invoke-SkywardGodot([string]$Name,[string[]]$Options){
    $log="$logs/$Name.log"
    & $Editor --headless --path Game @Options *> $log
    if($LASTEXITCODE -ne 0 -or (Select-String -Pattern '^(SCRIPT )?ERROR:|^FAILED' -Path $log)){
        Get-Content $log -Tail 25
        throw "$Name failed"
    }
    Write-Host "$Name passed"
}
Invoke-SkywardGodot 'import' @('--import')
if(!$SkipTests){
    foreach($test in 'steam_qa','qa','scenery_qa','runway_qa','reel_qa','pov_qa','home_qa','bay_qa','duel_qa','dogfight_qa','missile_tone_qa','pursuit_qa','flight_deck_qa','hotas_qa','f18_qa','j16_ocean_qa','f14_qa','raptor_lightning_qa'){
        $opts=@('--script',"$PWD/Tools/$test.gd",'--','--test','--steam-qa')
        if($test -eq 'f14_qa'){$opts+='--f14-preview'}
        if($test -eq 'raptor_lightning_qa'){$opts+='--f35-preview'}
        Invoke-SkywardGodot $test $opts
    }
}
& "$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319\csc.exe" /nologo /optimize+ /target:exe /platform:anycpu "/out:$content\Skyward-Encoder.exe" "$PWD\Tools\ReplayEncoder.cs"
if($LASTEXITCODE){throw 'Encoder build failed'}
$exe="$content/Skyward-II.exe"
Invoke-SkywardGodot 'steam-export' @('--export-release','Steam Windows x64',$exe)
$reader=[IO.BinaryReader]::new([IO.File]::OpenRead($exe))
try {
    $reader.BaseStream.Position=0x3c
    $reader.BaseStream.Position=$reader.ReadInt32()+4
    if($reader.ReadUInt16() -ne 0x8664){throw 'Incorrect CPU architecture'}
} finally {$reader.Dispose()}
if((Get-Item "$content/Skyward-II.pck").Length -lt 1MB){throw 'External game data pack was not generated'}
foreach($name in 'GODOT-COPYRIGHT.txt','GODOT-LICENSE.txt','OFL-NotoSansSC.txt'){
    Copy-Item -LiteralPath "Windows/$name" -Destination $content
}
Copy-Item -LiteralPath 'Steam/Guide.md' -Destination $content
Copy-Item -LiteralPath 'Steam/New-SteamPipe.ps1' -Destination $root
Copy-Item -LiteralPath 'Steam/Release.md' -Destination $root
New-Item -ItemType Directory -Path "$root/Templates","$root/Store" -Force | Out-Null
Copy-Item -LiteralPath 'Steam/app_build.template.vdf' -Destination "$root/Templates"
Copy-Item -LiteralPath 'Steam/StorePage.md' -Destination "$root/Store"
$manifest=Get-ChildItem -LiteralPath $content -File | Sort-Object Name | ForEach-Object {
    "$((Get-FileHash -LiteralPath $_.FullName).Hash)  $($_.Name)"
}
Set-Content -LiteralPath "$root/SHA256SUMS.txt" -Value $manifest -Encoding ascii
Write-Host "Depot built in $content. No Steam connection required."
