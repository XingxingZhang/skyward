# Run on a fresh GitHub-hosted Windows runner, never over a player's installation.
$ErrorActionPreference = 'Stop'
if ($env:GITHUB_ACTIONS -ne 'true' -or $env:HOSTED_RUNNER -ne 'github-hosted') {
    throw 'Installer tests require a disposable GitHub-hosted runner.'
}
$arch = [Runtime.InteropServices.RuntimeInformation]::OSArchitecture.ToString()
$dist = "$PSScriptRoot/../dist"
$setup = Get-Item "$dist/Skyward-Setup-*.exe"
$dir = "$env:LOCALAPPDATA\Programs\Skyward II"
$game = "$dir\Skyward-II.exe"
$save = "$env:APPDATA\Godot\app_userdata\凌空 SKYWARD II\pilot.cfg"
if ((Test-Path $dir) -or (Test-Path $save)) { throw 'Expected a clean machine' }
function Invoke-TestProcess($File, $Options) {
    $proc = Start-Process -FilePath $File -ArgumentList $Options -WindowStyle Hidden -PassThru
    if (!$proc.WaitForExit(90000) -or $proc.ExitCode -ne 0) { throw "Failed: $File" }
}
$quiet = '/VERYSILENT /SUPPRESSMSGBOXES /NORESTART'
$expected = (Get-FileHash "$dist/$arch/Skyward-II.exe").Hash
foreach ($pass in 1,2) {
    Invoke-TestProcess $setup.FullName $quiet
    if ((Get-FileHash $game).Hash -ne $expected) { throw "Wrong binary for $arch" }
    if ((Get-FileHash "$dir/Skyward-Encoder.exe").Hash -ne (Get-FileHash "$dist/$arch/Skyward-Encoder.exe").Hash) {
        throw 'Missing or incorrect video encoder'
    }
    foreach ($folder in 'DesktopDirectory','Programs') {
        $link = Join-Path ([Environment]::GetFolderPath($folder)) '凌空 SKYWARD II.lnk'
        if (!(Test-Path $link)) { throw "Missing shortcut $link" }
    }
    if ($pass -eq 1) {
        New-Item -ItemType Directory -Force (Split-Path $save) | Out-Null
        Set-Content $save @('[game]', 'quality=0')
        $before = (Get-FileHash $save).Hash
    }
    Invoke-TestProcess $game "--headless --quit-after 12 --log-file $env:RUNNER_TEMP/skyward.log"
    if (Select-String '^(SCRIPT )?ERROR:' "$env:RUNNER_TEMP/skyward.log") { throw 'Game failed' }
    if ((Get-FileHash $save).Hash -ne $before) { throw 'Save changed' }
}
$uninstaller = Get-Item "$dir/unins*.exe"
Invoke-TestProcess $uninstaller.FullName $quiet
if ((Test-Path $game) -or (Get-FileHash $save).Hash -ne $before) { throw 'Uninstall failed' }
Write-Host "Passed install, upgrade, launch, uninstall and save checks for $arch"
