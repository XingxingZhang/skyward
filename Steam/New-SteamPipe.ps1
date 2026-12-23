#Requires -Version 7.0
[CmdletBinding()]
param(
    [Parameter(Mandatory)][ValidateRange(1,4294967295)][long]$AppId,
    [Parameter(Mandatory)][ValidateRange(1,4294967295)][long]$DepotId,
    [string]$Root = $PSScriptRoot,
    [switch]$UploadConfig
)
$ErrorActionPreference='Stop'
if ($AppId -eq 480 -or $AppId -eq $DepotId) { throw 'Use the real, distinct App ID and Windows Depot ID assigned to this title in Steamworks.' }
$Root=(Resolve-Path -LiteralPath $Root).Path
$content=Join-Path $Root 'content'
$expected=@('Skyward-II.exe','Skyward-II.pck','Skyward-Encoder.exe','GODOT-COPYRIGHT.txt','GODOT-LICENSE.txt','OFL-NotoSansSC.txt','Guide.md')
$items=@(Get-ChildItem -LiteralPath $content -Force)
if($items.Count -ne $expected.Count){ throw 'Unexpected depot contents. Restore the clean content folder.' }
$hashes=Get-Content -LiteralPath (Join-Path $Root 'SHA256SUMS.txt')
foreach ($f in $items){
    if($f.Name -cnotin $expected -or $f.PSIsContainer -or ($f.Attributes -band [IO.FileAttributes]::ReparsePoint) -or $f.Length -lt 1){ throw "Unexpected item $($f.Name)" }
    $hash=(Get-FileHash -LiteralPath $f.FullName -Algorithm SHA256).Hash
    if("$hash  $($f.Name)" -notin $hashes){ throw "File changed since build: $($f.Name)" }
}
$dir=(New-Item -Force -ItemType Directory -Path (Join-Path $Root 'scripts')).FullName
New-Item -Force -ItemType Directory -Path (Join-Path $Root 'output') | Out-Null
$preview=if($UploadConfig){'0'}else{'1'}
$type=if($UploadConfig){'upload'}else{'preview'}
$vdf=@"
"AppBuild"
{
    "AppID" "$AppId"
    "Desc" "Skyward II Windows x64"
    "Preview" "$preview"
    "ContentRoot" "..\content"
    "BuildOutput" "..\output"
    "Depots"
    {
        "$DepotId"
        {
"@
foreach ($name in $expected){
    $vdf+=@"

            "FileMapping"
            {
                "LocalPath" "$name"
                "DepotPath" "."
                "Recursive" "0"
            }
"@
}
$vdf+=@"

        }
    }
}
"@
$file=Join-Path $dir "app_build_${AppId}_$type.vdf"
Set-Content -LiteralPath $file -Value $vdf -Encoding ASCII
Write-Host "Wrote $file"
Write-Host 'Configuration only. No login, upload, branch change or release was performed.'
