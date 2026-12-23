<#
.SYNOPSIS
Packages the Flutter Windows release bundle of Weitblick as an installer and as a ZIP archive.

.DESCRIPTION
Runs the same way locally and in .github/workflows/release.yml. Example, from the repository root:

    cd apps/desktop; flutter build windows --release; cd ../..
    packaging/windows/build_installer.ps1 `
      -Bundle apps/desktop/build/windows/x64/runner/Release -Version 0.1.0 -OutputDir build/windows

writes Weitblick-0.1.0-windows-x64-setup.exe and Weitblick-0.1.0-windows-x64.zip.

It downloads a pinned release of Inno Setup, verifies its SHA-256 and unpacks it in portable mode
into $env:WEITBLICK_INNO_CACHE (default: %LOCALAPPDATA%\weitblick-innosetup); nothing is installed.

The bundle contains all it needs: the app, the Flutter engine, the plugins and the Visual C++
runtime. The files are not signed, so SmartScreen warns about a download.
#>
param(
  [Parameter(Mandatory)] [string] $Bundle,
  [Parameter(Mandatory)] [string] $Version,
  [Parameter(Mandatory)] [string] $OutputDir
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
# Without this Windows PowerShell 5.1 downloads very slowly.
$ProgressPreference = 'SilentlyContinue'

# Pinned tool. Update version and SHA-256 together.
$innoVersion = '6.7.4'
$innoSha256 = 'a549929319f9120716677c685535ca4671e4b937b5fdc87e2585f32d8eb30e8c'
$innoTag = 'is-' + $innoVersion.Replace('.', '_')
$innoUrl = "https://github.com/jrsoftware/issrc/releases/download/$innoTag/innosetup-$innoVersion.exe"

if ($Version -notmatch '^(\d+\.\d+\.\d+)(-[0-9A-Za-z.-]+)?$') {
  throw "Not a version: $Version"
}
$numericVersion = $Matches[1]

$bundlePath = (Resolve-Path $Bundle).Path
foreach ($file in 'weitblick.exe', 'flutter_windows.dll', 'data\app.so', 'vcruntime140.dll', 'msvcp140.dll') {
  if (-not (Test-Path (Join-Path $bundlePath $file))) {
    throw "$file is missing in $bundlePath; run 'flutter build windows --release'"
  }
}
$outputPath = (New-Item -ItemType Directory -Force $OutputDir).FullName

$cache = $env:WEITBLICK_INNO_CACHE
if (-not $cache) { $cache = Join-Path $env:LOCALAPPDATA 'weitblick-innosetup' }
$innoDir = Join-Path $cache $innoVersion
$compiler = Join-Path $innoDir 'ISCC.exe'
if (-not (Test-Path $compiler)) {
  New-Item -ItemType Directory -Force $cache | Out-Null
  $setup = Join-Path $cache "innosetup-$innoVersion.exe"
  Invoke-WebRequest -UseBasicParsing -Uri $innoUrl -OutFile $setup
  $actual = (Get-FileHash -Algorithm SHA256 $setup).Hash
  if ($actual -ne $innoSha256) {
    Remove-Item $setup
    throw "SHA-256 of Inno Setup $innoVersion is $actual, expected $innoSha256"
  }
  $arguments = '/PORTABLE=1', '/CURRENTUSER', '/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART', "/DIR=`"$innoDir`""
  $process = Start-Process $setup -ArgumentList $arguments -Wait -PassThru
  Remove-Item $setup
  if ($process.ExitCode -ne 0 -or -not (Test-Path $compiler)) {
    throw "Unpacking Inno Setup failed with exit code $($process.ExitCode)"
  }
}

$name = "Weitblick-$Version-windows-x64"
& $compiler /Qp "/DAppVersion=$Version" "/DNumericVersion=$numericVersion" "/DBundleDir=$bundlePath" `
  "/DOutputDir=$outputPath" "/DOutputName=$name-setup" (Join-Path $PSScriptRoot 'weitblick.iss')
if ($LASTEXITCODE -ne 0) { throw "Inno Setup failed with exit code $LASTEXITCODE" }

# The ZIP holds one folder, so unpacking it never scatters files.
$staging = Join-Path ([IO.Path]::GetTempPath()) ([Guid]::NewGuid())
try {
  New-Item -ItemType Directory $staging | Out-Null
  Copy-Item -Recurse $bundlePath (Join-Path $staging 'Weitblick')
  Compress-Archive -Force -Path (Join-Path $staging 'Weitblick') -DestinationPath (Join-Path $outputPath "$name.zip")
} finally {
  Remove-Item -Recurse -Force $staging -ErrorAction SilentlyContinue
}

Get-ChildItem $outputPath -Filter "$name*" | ForEach-Object { '{0}  {1:N1} MB' -f $_.FullName, ($_.Length / 1MB) }
