param([string]$Installer = "$env:USERPROFILE\Downloads\11-26-26 Builds\OBS-Safe-Launch-2.0.7-Rust-Test-Source\dist\OBS-Safe-Launch-Setup-2.0.7-x64.exe", [switch]$Publish)
$ErrorActionPreference='Stop'
$dest='D:\GitHub\OBS-Safe-Launch'
$repo='tcdoverlord/OBS-Safe-Launch'
function Run { param([string]$Exe,[string[]]$Arguments) & $Exe @Arguments; if($LASTEXITCODE -ne 0){throw "$Exe failed ($LASTEXITCODE)"} }
if (!(Test-Path -LiteralPath $Installer -PathType Leaf)) {throw "Installer missing: $Installer"}
if ((Split-Path $Installer -Leaf) -ne 'OBS-Safe-Launch-Setup-2.0.7-x64.exe') {throw 'Unexpected installer filename.'}
$Installer=(Resolve-Path -LiteralPath $Installer).Path
if (!(Get-Command git -ErrorAction SilentlyContinue)) {throw 'Install Git first.'}
if ($Publish -and !(Get-Command gh -ErrorAction SilentlyContinue)) {throw 'Install GitHub CLI (gh) and run gh auth login first.'}
if ((Test-Path $dest) -and @(Get-ChildItem -LiteralPath $dest -Force).Count -gt 0) {throw "Destination already contains files; refusing to overwrite: $dest"}
New-Item -ItemType Directory -Force -Path $dest | Out-Null
foreach($name in @('index.html','README.md','.nojekyll','assets','.gitignore')) {Copy-Item -LiteralPath (Join-Path $PSScriptRoot $name) -Destination $dest -Recurse}
$releaseDir=Join-Path $dest 'release-assets'; New-Item -ItemType Directory -Force $releaseDir | Out-Null
$asset=Join-Path $releaseDir (Split-Path $Installer -Leaf); Copy-Item -LiteralPath $Installer -Destination $asset
$hash=(Get-FileHash -LiteralPath $asset -Algorithm SHA256).Hash.ToLowerInvariant(); "$hash  $(Split-Path $asset -Leaf)" | Set-Content (Join-Path $releaseDir 'SHA256SUMS.txt') -Encoding ASCII
Get-AuthenticodeSignature -FilePath $asset | Select-Object Status,StatusMessage | Format-List
Set-Location $dest
Run git @('init','-b','main'); Run git @('add','.'); Run git @('commit','-m','Launch OBS Safe Launch download website')
if($Publish){
 Run gh @('auth','status')
 Run gh @('repo','create',$repo,'--public','--source=.','--remote=origin','--push')
 Run gh @('release','create','v2.0.7',$asset,(Join-Path $releaseDir 'SHA256SUMS.txt'),'--repo',$repo,'--target','main','--title','OBS Safe Launch 2.0.7 - Privacy Guard Edition','--prerelease','--notes','First public Windows installer. Optional OBSBOT inbound rules persist until disabled. Firewall configuration verified locally; third-party enforcement not established. Test off-air and disable Privacy Guard before uninstalling.')
 Run gh @('api','--method','POST',"repos/$repo/pages",'-f','source[branch]=main','-f','source[path]=/')
} else {Write-Host 'Local repository prepared. See manual publishing instructions.'}
