#!/usr/bin/env pwsh
<#
.SYNOPSIS
    Build MSI installer for TWeight RS232 Bridge using WiX Toolset v5

.PARAMETER Version
    Version number (default: reads from version.json)

.PARAMETER Clean
    Clean output before building

.EXAMPLE
    .\Build-MSI.ps1

.EXAMPLE
    .\Build-MSI.ps1 -Version "1.0.6"
#>

param(
    [string]$Version = "",
    [switch]$Clean
)

$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $MyInvocation.MyCommand.Path
$PublishDir = Join-Path $Root "publish"
$InstallerDir = Join-Path $Root "installer"
$OutputDir = Join-Path $Root "output"

Write-Host "" 
Write-Host "TWeight RS232 Bridge - MSI Installer Builder" -ForegroundColor Cyan
Write-Host "" 

# Check WiX installation
Write-Host "Checking WiX Toolset..." -ForegroundColor Green
$wixVersion = & wix --version 2>$null
if (-not $wixVersion) {
    Write-Host "WiX Toolset not found. Installing..." -ForegroundColor Yellow
    dotnet tool install --global wix
    $wixVersion = & wix --version
}
Write-Host "WiX Version: $wixVersion" -ForegroundColor DarkGray

# Install WiX extensions
Write-Host "Installing WiX extensions..." -ForegroundColor Green
wix extension add WixToolset.UI.wixext/5.0.2 2>$null
wix extension add WixToolset.Firewall.wixext/5.0.2 2>$null
wix extension add WixToolset.Util.wixext/5.0.2 2>$null
Write-Host "Extensions installed" -ForegroundColor DarkGray

# Get version
if (-not $Version) {
    $versionFile = Join-Path $Root "version.json"
    if (Test-Path $versionFile) {
        $versionInfo = Get-Content $versionFile | ConvertFrom-Json
        $Version = $versionInfo.version
    } else {
        $Version = "1.0.5"
    }
}
Write-Host "Version: $Version" -ForegroundColor Green

# Ensure publish exists
if (-not (Test-Path $PublishDir)) {
    Write-Host "Publishing application first..." -ForegroundColor Yellow
    Push-Location $Root
    dotnet publish src/TWeight.RS232Bridge.Service/TWeight.RS232Bridge.Service.csproj `
        -c Release -r win-x64 --self-contained -o $PublishDir
    Pop-Location
}

# Create output directory
if ($Clean -and (Test-Path $OutputDir)) {
    Remove-Item -Path $OutputDir -Recurse -Force
}
New-Item -ItemType Directory -Path $OutputDir -Force | Out-Null

# Create temporary WiX project directory
$WixBuildDir = Join-Path $Root "wix-build"
if (Test-Path $WixBuildDir) {
    Remove-Item -Path $WixBuildDir -Recurse -Force
}
New-Item -ItemType Directory -Path $WixBuildDir -Force | Out-Null

Write-Host "Generating file components..." -ForegroundColor Green

# Generate Files.wxs with all publish files
$filesContentBuilder = New-Object System.Text.StringBuilder
[void]$filesContentBuilder.AppendLine('<?xml version="1.0" encoding="UTF-8"?>')
[void]$filesContentBuilder.AppendLine('<Wix xmlns="http://wixtoolset.org/schemas/v4/wxs">')
[void]$filesContentBuilder.AppendLine('  <Fragment>')
[void]$filesContentBuilder.AppendLine('    <ComponentGroup Id="AllFiles" Directory="INSTALLFOLDER">')

$fileId = 0
$allFiles = Get-ChildItem -Path $PublishDir -Recurse -File

foreach ($file in $allFiles) {
    $fileId++
    $componentId = "File_$fileId"
    $fileIdStr = "FileId_$fileId"
    $guid = [System.Guid]::NewGuid().ToString().ToUpper()

    $escapedPath = $file.FullName.Replace("'", "''")

    [void]$filesContentBuilder.AppendLine('')
    [void]$filesContentBuilder.AppendLine(('      <Component Id="{0}" Guid="{1}">' -f $componentId, $guid))
    [void]$filesContentBuilder.AppendLine(('        <File Id="{0}" Source="{1}" KeyPath="yes" />' -f $fileIdStr, $escapedPath))
    [void]$filesContentBuilder.AppendLine('      </Component>')
}

[void]$filesContentBuilder.AppendLine('')
[void]$filesContentBuilder.AppendLine('    </ComponentGroup>')
[void]$filesContentBuilder.AppendLine('  </Fragment>')
[void]$filesContentBuilder.AppendLine('</Wix>')

$filesContent = $filesContentBuilder.ToString()

$filesWxs = Join-Path $WixBuildDir "Files.wxs"
$filesContent | Out-File -FilePath $filesWxs -Encoding UTF8

Write-Host "Generated $($allFiles.Count) file components" -ForegroundColor DarkGray

# Create simplified main Package.wxs
$packageContentBuilder = New-Object System.Text.StringBuilder
[void]$packageContentBuilder.AppendLine('<?xml version="1.0" encoding="UTF-8"?>')
[void]$packageContentBuilder.AppendLine('<Wix xmlns="http://wixtoolset.org/schemas/v4/wxs"')
[void]$packageContentBuilder.AppendLine('     xmlns:ui="http://wixtoolset.org/schemas/v4/wxs/ui">')
[void]$packageContentBuilder.AppendLine('')
[void]$packageContentBuilder.AppendLine('  <Package Name="TWeight RS232 Bridge"')
[void]$packageContentBuilder.AppendLine('           Manufacturer="TWeight"')
[void]$packageContentBuilder.AppendLine(('           Version="{0}.0"' -f $Version))
[void]$packageContentBuilder.AppendLine('           UpgradeCode="6A8B9C0D-1E2F-3A4B-5C6D-7E8F9A0B1C2D"')
[void]$packageContentBuilder.AppendLine('           Scope="perMachine"')
[void]$packageContentBuilder.AppendLine('           InstallerVersion="500">')
[void]$packageContentBuilder.AppendLine('')
[void]$packageContentBuilder.AppendLine('    <SummaryInformation Description="TWeight RS232 Bridge Windows Service"')
[void]$packageContentBuilder.AppendLine('                        Manufacturer="TWeight" />')
[void]$packageContentBuilder.AppendLine('')
[void]$packageContentBuilder.AppendLine('    <MajorUpgrade DowngradeErrorMessage="A newer version of [ProductName] is already installed."')
[void]$packageContentBuilder.AppendLine('                  Schedule="afterInstallInitialize" />')
[void]$packageContentBuilder.AppendLine('')
[void]$packageContentBuilder.AppendLine('    <MediaTemplate EmbedCab="yes" CompressionLevel="high" />')
[void]$packageContentBuilder.AppendLine('')
[void]$packageContentBuilder.AppendLine('    <Feature Id="ProductFeature" Title="TWeight RS232 Bridge" Level="1">')
[void]$packageContentBuilder.AppendLine('      <ComponentGroupRef Id="AllFiles" />')
[void]$packageContentBuilder.AppendLine('      <ComponentRef Id="ServiceComponent" />')
[void]$packageContentBuilder.AppendLine('      <ComponentRef Id="ProgramMenuDir" />')
[void]$packageContentBuilder.AppendLine('    </Feature>')
[void]$packageContentBuilder.AppendLine('')
[void]$packageContentBuilder.AppendLine('    <ui:WixUI Id="WixUI_InstallDir" InstallDirectory="INSTALLFOLDER" />')
[void]$packageContentBuilder.AppendLine(('    <WixVariable Id="WixUILicenseRtf" Value="{0}\License.rtf" />' -f $InstallerDir))
[void]$packageContentBuilder.AppendLine('')
[void]$packageContentBuilder.AppendLine(('    <Icon Id="AppIcon" SourceFile="{0}\icon.ico" />' -f $InstallerDir))
[void]$packageContentBuilder.AppendLine('    <Property Id="ARPPRODUCTICON" Value="AppIcon" />')
[void]$packageContentBuilder.AppendLine('    <Property Id="ARPHELPLINK" Value="https://github.com/natthakhacha/Tweightv3" />')
[void]$packageContentBuilder.AppendLine('')
[void]$packageContentBuilder.AppendLine('  </Package>')
[void]$packageContentBuilder.AppendLine('')
[void]$packageContentBuilder.AppendLine('  <Fragment>')
[void]$packageContentBuilder.AppendLine('    <StandardDirectory Id="ProgramFiles64Folder">')
[void]$packageContentBuilder.AppendLine('      <Directory Id="ManufacturerFolder" Name="TWeight">')
[void]$packageContentBuilder.AppendLine('        <Directory Id="INSTALLFOLDER" Name="RS232Bridge">')
[void]$packageContentBuilder.AppendLine('          <Directory Id="LogsFolder" Name="logs" />')
[void]$packageContentBuilder.AppendLine('          <Directory Id="CertsFolder" Name="certs" />')
[void]$packageContentBuilder.AppendLine('        </Directory>')
[void]$packageContentBuilder.AppendLine('      </Directory>')
[void]$packageContentBuilder.AppendLine('    </StandardDirectory>')
[void]$packageContentBuilder.AppendLine('')
[void]$packageContentBuilder.AppendLine('    <StandardDirectory Id="ProgramMenuFolder">')
[void]$packageContentBuilder.AppendLine('      <Directory Id="ApplicationProgramsFolder" Name="TWeight RS232 Bridge" />')
[void]$packageContentBuilder.AppendLine('    </StandardDirectory>')
[void]$packageContentBuilder.AppendLine('  </Fragment>')
[void]$packageContentBuilder.AppendLine('')
[void]$packageContentBuilder.AppendLine('  <Fragment>')
[void]$packageContentBuilder.AppendLine('    <Component Id="ServiceComponent" Guid="1A2B3C4D-5E6F-7A8B-9C0D-1E2F3A4B5C6E" Directory="INSTALLFOLDER">')
[void]$packageContentBuilder.AppendLine(('      <File Id="ServiceExe" Source="{0}\TWeight.RS232Bridge.Service.exe" KeyPath="yes" />' -f $PublishDir))
[void]$packageContentBuilder.AppendLine('')
[void]$packageContentBuilder.AppendLine('      <ServiceInstall Id="ServiceInstaller"')
[void]$packageContentBuilder.AppendLine('                      Type="ownProcess"')
[void]$packageContentBuilder.AppendLine('                      Name="TWeightRS232Bridge"')
[void]$packageContentBuilder.AppendLine('                      DisplayName="TWeight RS232 Bridge"')
[void]$packageContentBuilder.AppendLine('                      Description="RS232 to WebSocket Bridge for TWeight weighing systems. Provides serial port access via WebSocket and REST API."')
[void]$packageContentBuilder.AppendLine('                      Start="auto"')
[void]$packageContentBuilder.AppendLine('                      Account="LocalSystem"')
[void]$packageContentBuilder.AppendLine('                      ErrorControl="normal" />')
[void]$packageContentBuilder.AppendLine('')
[void]$packageContentBuilder.AppendLine('      <ServiceControl Id="ServiceControl"')
[void]$packageContentBuilder.AppendLine('                      Name="TWeightRS232Bridge"')
[void]$packageContentBuilder.AppendLine('                      Start="install"')
[void]$packageContentBuilder.AppendLine('                      Stop="both"')
[void]$packageContentBuilder.AppendLine('                      Remove="uninstall"')
[void]$packageContentBuilder.AppendLine('                      Wait="yes" />')
[void]$packageContentBuilder.AppendLine('    </Component>')
[void]$packageContentBuilder.AppendLine('')
[void]$packageContentBuilder.AppendLine('    <Component Id="ProgramMenuDir" Guid="7A8B9C0D-2E3F-4A5B-6C7D-8E9F0A1B2C3E" Directory="ApplicationProgramsFolder">')
[void]$packageContentBuilder.AppendLine('      <Shortcut Id="UninstallShortcut"')
[void]$packageContentBuilder.AppendLine('                Name="Uninstall TWeight RS232 Bridge"')
[void]$packageContentBuilder.AppendLine('                Description="Uninstall TWeight RS232 Bridge"')
[void]$packageContentBuilder.AppendLine('                Target="[SystemFolder]msiexec.exe"')
[void]$packageContentBuilder.AppendLine('                Arguments="/x [ProductCode]" />')
[void]$packageContentBuilder.AppendLine('      <RemoveFolder Id="CleanUpShortCut" On="uninstall" />')
[void]$packageContentBuilder.AppendLine('      <RegistryValue Root="HKCU" Key="Software\TWeight\RS232Bridge" Name="installed" Type="integer" Value="1" KeyPath="yes" />')
[void]$packageContentBuilder.AppendLine('    </Component>')
[void]$packageContentBuilder.AppendLine('  </Fragment>')
[void]$packageContentBuilder.AppendLine('')
[void]$packageContentBuilder.AppendLine('</Wix>')

$packageContent = $packageContentBuilder.ToString()

$packageWxs = Join-Path $WixBuildDir "Package.wxs"
$packageContent | Out-File -FilePath $packageWxs -Encoding UTF8

# Create a simple icon if not exists
$iconPath = Join-Path $InstallerDir "icon.ico"
if (-not (Test-Path $iconPath)) {
    Write-Host "Creating placeholder icon..." -ForegroundColor Yellow
    $icoHeader = [byte[]]@(0,0,1,0,1,0,1,1,0,0,1,0,24,0,48,0,0,0,22,0,0,0)
    $bmpHeader = [byte[]]@(40,0,0,0,1,0,0,0,2,0,0,0,1,0,24,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0)
    $pixelData = [byte[]]@(0,120,215,0,0,0,0,0)
    $icoData = $icoHeader + $bmpHeader + $pixelData
    [System.IO.File]::WriteAllBytes($iconPath, $icoData)
    Write-Host "Placeholder icon created" -ForegroundColor DarkGray
}

Write-Host "Building MSI installer..." -ForegroundColor Green

$msiName = "TWeightRS232Bridge-v$Version.msi"
$msiPath = Join-Path $OutputDir $msiName

try {
    Push-Location $WixBuildDir

    $buildArgs = @(
        "build",
        "-o", $msiPath,
        "-ext", "WixToolset.UI.wixext",
        "-d", "PublishDir=$PublishDir",
        "Package.wxs",
        "Files.wxs"
    )

    Write-Host "Running: wix $($buildArgs -join ' ')" -ForegroundColor DarkGray
    & wix @buildArgs

    if ($LASTEXITCODE -ne 0) {
        throw "WiX build failed with exit code $LASTEXITCODE"
    }

    Pop-Location

    if (Test-Path $msiPath) {
        $msiSize = [math]::Round((Get-Item $msiPath).Length / 1MB, 2)
        Write-Host "MSI Build Successful" -ForegroundColor Green
        Write-Host "Output: $msiPath" -ForegroundColor Cyan
        Write-Host "Size: $msiSize MB" -ForegroundColor Cyan
    } else {
        throw "MSI file was not created"
    }
}
catch {
    Write-Host "Build failed: $_" -ForegroundColor Red
    Pop-Location -ErrorAction SilentlyContinue
    exit 1
}
finally {
    if (Test-Path $WixBuildDir) {
        Remove-Item -Path $WixBuildDir -Recurse -Force -ErrorAction SilentlyContinue
    }
}

Write-Host "Done" -ForegroundColor Green
<#
#!/usr/bin/env pwsh
<#
.SYNOPSIS
    Build MSI installer for TWeight RS232 Bridge using WiX Toolset v5

.PARAMETER Version
    Version number (default: reads from version.json)

.PARAMETER Clean
    Clean output before building

.EXAMPLE
    .\Build-MSI.ps1

.EXAMPLE
    .\Build-MSI.ps1 -Version "1.0.6"
#>

param(
    [string]$Version = "",
    [switch]$Clean
)

$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $MyInvocation.MyCommand.Path
$PublishDir = Join-Path $Root "publish"
$InstallerDir = Join-Path $Root "installer"
$OutputDir = Join-Path $Root "output"

Write-Host ""
Write-Host "===============================================" -ForegroundColor Cyan
Write-Host " TWeight RS232 Bridge - MSI Installer Builder " -ForegroundColor Cyan
Write-Host "===============================================" -ForegroundColor Cyan
Write-Host ""

# Check WiX installation
Write-Host "Checking WiX Toolset..." -ForegroundColor Green
$wixVersion = & wix --version 2>$null
if (-not $wixVersion) {
    Write-Host "WiX Toolset not found. Installing..." -ForegroundColor Yellow
    dotnet tool install --global wix
    $wixVersion = & wix --version
}
Write-Host "WiX Version: $wixVersion" -ForegroundColor DarkGray

# Install WiX extensions
Write-Host "Installing WiX extensions..." -ForegroundColor Green
wix extension add WixToolset.UI.wixext/5.0.2 2>$null
wix extension add WixToolset.Firewall.wixext/5.0.2 2>$null
wix extension add WixToolset.Util.wixext/5.0.2 2>$null
Write-Host "Extensions installed" -ForegroundColor DarkGray

# Get version
if (-not $Version) {
    $versionFile = Join-Path $Root "version.json"
    if (Test-Path $versionFile) {
        $versionInfo = Get-Content $versionFile | ConvertFrom-Json
        $Version = $versionInfo.version
    } else {
        $Version = "1.0.5"
    }
}
Write-Host "Version: $Version" -ForegroundColor Green

# Ensure publish exists
if (-not (Test-Path $PublishDir)) {
    Write-Host "Publishing application first..." -ForegroundColor Yellow
    Push-Location $Root
    dotnet publish src/TWeight.RS232Bridge.Service/TWeight.RS232Bridge.Service.csproj `
        -c Release -r win-x64 --self-contained -o $PublishDir
    Pop-Location
}

# Create output directory
if ($Clean -and (Test-Path $OutputDir)) {
    Remove-Item -Path $OutputDir -Recurse -Force
}
New-Item -ItemType Directory -Path $OutputDir -Force | Out-Null

# Create temporary WiX project directory
$WixBuildDir = Join-Path $Root "wix-build"
if (Test-Path $WixBuildDir) {
    Remove-Item -Path $WixBuildDir -Recurse -Force
}
New-Item -ItemType Directory -Path $WixBuildDir -Force | Out-Null

Write-Host "Generating file components..." -ForegroundColor Green

# Generate Files.wxs with all publish files
$filesContentBuilder = New-Object System.Text.StringBuilder
[void]$filesContentBuilder.AppendLine('<?xml version="1.0" encoding="UTF-8"?>')
[void]$filesContentBuilder.AppendLine('<Wix xmlns="http://wixtoolset.org/schemas/v4/wxs">')
[void]$filesContentBuilder.AppendLine('  <Fragment>')
[void]$filesContentBuilder.AppendLine('    <ComponentGroup Id="AllFiles" Directory="INSTALLFOLDER">')

$fileId = 0
$allFiles = Get-ChildItem -Path $PublishDir -Recurse -File

foreach ($file in $allFiles) {
    $fileId++
    $componentId = "File_$fileId"
    $fileIdStr = "FileId_$fileId"
    $guid = [System.Guid]::NewGuid().ToString().ToUpper()

    $escapedPath = $file.FullName.Replace("'", "''")

    [void]$filesContentBuilder.AppendLine('')
    [void]$filesContentBuilder.AppendLine(('      <Component Id="{0}" Guid="{1}">' -f $componentId, $guid))
    [void]$filesContentBuilder.AppendLine(('        <File Id="{0}" Source="{1}" KeyPath="yes" />' -f $fileIdStr, $escapedPath))
    [void]$filesContentBuilder.AppendLine('      </Component>')
}

[void]$filesContentBuilder.AppendLine('')
[void]$filesContentBuilder.AppendLine('    </ComponentGroup>')
[void]$filesContentBuilder.AppendLine('  </Fragment>')
[void]$filesContentBuilder.AppendLine('</Wix>')

$filesContent = $filesContentBuilder.ToString()

$filesWxs = Join-Path $WixBuildDir "Files.wxs"
$filesContent | Out-File -FilePath $filesWxs -Encoding UTF8

Write-Host "Generated $($allFiles.Count) file components" -ForegroundColor DarkGray

# Create simplified main Package.wxs
$packageContentBuilder = New-Object System.Text.StringBuilder
[void]$packageContentBuilder.AppendLine('<?xml version="1.0" encoding="UTF-8"?>')
[void]$packageContentBuilder.AppendLine('<Wix xmlns="http://wixtoolset.org/schemas/v4/wxs"')
[void]$packageContentBuilder.AppendLine('     xmlns:ui="http://wixtoolset.org/schemas/v4/wxs/ui">')
[void]$packageContentBuilder.AppendLine('')
[void]$packageContentBuilder.AppendLine('  <Package Name="TWeight RS232 Bridge"')
[void]$packageContentBuilder.AppendLine('           Manufacturer="TWeight"')
[void]$packageContentBuilder.AppendLine(('           Version="{0}.0"' -f $Version))
[void]$packageContentBuilder.AppendLine('           UpgradeCode="6A8B9C0D-1E2F-3A4B-5C6D-7E8F9A0B1C2D"')
[void]$packageContentBuilder.AppendLine('           Scope="perMachine"')
[void]$packageContentBuilder.AppendLine('           InstallerVersion="500">')
[void]$packageContentBuilder.AppendLine('')
[void]$packageContentBuilder.AppendLine('    <SummaryInformation Description="TWeight RS232 Bridge Windows Service"')
[void]$packageContentBuilder.AppendLine('                        Manufacturer="TWeight" />')
[void]$packageContentBuilder.AppendLine('')
[void]$packageContentBuilder.AppendLine('    <MajorUpgrade DowngradeErrorMessage="A newer version of [ProductName] is already installed."')
[void]$packageContentBuilder.AppendLine('                  Schedule="afterInstallInitialize" />')
[void]$packageContentBuilder.AppendLine('')
[void]$packageContentBuilder.AppendLine('    <MediaTemplate EmbedCab="yes" CompressionLevel="high" />')
[void]$packageContentBuilder.AppendLine('')
[void]$packageContentBuilder.AppendLine('    <Feature Id="ProductFeature" Title="TWeight RS232 Bridge" Level="1">')
[void]$packageContentBuilder.AppendLine('      <ComponentGroupRef Id="AllFiles" />')
[void]$packageContentBuilder.AppendLine('      <ComponentRef Id="ServiceComponent" />')
[void]$packageContentBuilder.AppendLine('      <ComponentRef Id="ProgramMenuDir" />')
[void]$packageContentBuilder.AppendLine('    </Feature>')
[void]$packageContentBuilder.AppendLine('')
[void]$packageContentBuilder.AppendLine('    <ui:WixUI Id="WixUI_InstallDir" InstallDirectory="INSTALLFOLDER" />')
[void]$packageContentBuilder.AppendLine(('    <WixVariable Id="WixUILicenseRtf" Value="{0}\License.rtf" />' -f $InstallerDir))
[void]$packageContentBuilder.AppendLine('')
[void]$packageContentBuilder.AppendLine(('    <Icon Id="AppIcon" SourceFile="{0}\icon.ico" />' -f $InstallerDir))
[void]$packageContentBuilder.AppendLine('    <Property Id="ARPPRODUCTICON" Value="AppIcon" />')
[void]$packageContentBuilder.AppendLine('    <Property Id="ARPHELPLINK" Value="https://github.com/natthakhacha/Tweightv3" />')
[void]$packageContentBuilder.AppendLine('')
[void]$packageContentBuilder.AppendLine('  </Package>')
[void]$packageContentBuilder.AppendLine('')
[void]$packageContentBuilder.AppendLine('  <Fragment>')
[void]$packageContentBuilder.AppendLine('    <StandardDirectory Id="ProgramFiles64Folder">')
[void]$packageContentBuilder.AppendLine('      <Directory Id="ManufacturerFolder" Name="TWeight">')
[void]$packageContentBuilder.AppendLine('        <Directory Id="INSTALLFOLDER" Name="RS232Bridge">')
[void]$packageContentBuilder.AppendLine('          <Directory Id="LogsFolder" Name="logs" />')
[void]$packageContentBuilder.AppendLine('          <Directory Id="CertsFolder" Name="certs" />')
[void]$packageContentBuilder.AppendLine('        </Directory>')
[void]$packageContentBuilder.AppendLine('      </Directory>')
[void]$packageContentBuilder.AppendLine('    </StandardDirectory>')
[void]$packageContentBuilder.AppendLine('')
[void]$packageContentBuilder.AppendLine('    <StandardDirectory Id="ProgramMenuFolder">')
[void]$packageContentBuilder.AppendLine('      <Directory Id="ApplicationProgramsFolder" Name="TWeight RS232 Bridge" />')
[void]$packageContentBuilder.AppendLine('    </StandardDirectory>')
[void]$packageContentBuilder.AppendLine('  </Fragment>')
[void]$packageContentBuilder.AppendLine('')
[void]$packageContentBuilder.AppendLine('  <Fragment>')
[void]$packageContentBuilder.AppendLine('    <Component Id="ServiceComponent" Guid="1A2B3C4D-5E6F-7A8B-9C0D-1E2F3A4B5C6E" Directory="INSTALLFOLDER">')
[void]$packageContentBuilder.AppendLine(('      <File Id="ServiceExe" Source="{0}\TWeight.RS232Bridge.Service.exe" KeyPath="yes" />' -f $PublishDir))
[void]$packageContentBuilder.AppendLine('')
[void]$packageContentBuilder.AppendLine('      <ServiceInstall Id="ServiceInstaller"')
[void]$packageContentBuilder.AppendLine('                      Type="ownProcess"')
[void]$packageContentBuilder.AppendLine('                      Name="TWeightRS232Bridge"')
[void]$packageContentBuilder.AppendLine('                      DisplayName="TWeight RS232 Bridge"')
[void]$packageContentBuilder.AppendLine('                      Description="RS232 to WebSocket Bridge for TWeight weighing systems. Provides serial port access via WebSocket and REST API."')
[void]$packageContentBuilder.AppendLine('                      Start="auto"')
[void]$packageContentBuilder.AppendLine('                      Account="LocalSystem"')
[void]$packageContentBuilder.AppendLine('                      ErrorControl="normal" />')
[void]$packageContentBuilder.AppendLine('')
[void]$packageContentBuilder.AppendLine('      <ServiceControl Id="ServiceControl"')
[void]$packageContentBuilder.AppendLine('                      Name="TWeightRS232Bridge"')
[void]$packageContentBuilder.AppendLine('                      Start="install"')
[void]$packageContentBuilder.AppendLine('                      Stop="both"')
[void]$packageContentBuilder.AppendLine('                      Remove="uninstall"')
[void]$packageContentBuilder.AppendLine('                      Wait="yes" />')
[void]$packageContentBuilder.AppendLine('    </Component>')
[void]$packageContentBuilder.AppendLine('')
[void]$packageContentBuilder.AppendLine('    <Component Id="ProgramMenuDir" Guid="7A8B9C0D-2E3F-4A5B-6C7D-8E9F0A1B2C3E" Directory="ApplicationProgramsFolder">')
[void]$packageContentBuilder.AppendLine('      <Shortcut Id="UninstallShortcut"')
[void]$packageContentBuilder.AppendLine('                Name="Uninstall TWeight RS232 Bridge"')
[void]$packageContentBuilder.AppendLine('                Description="Uninstall TWeight RS232 Bridge"')
[void]$packageContentBuilder.AppendLine('                Target="[SystemFolder]msiexec.exe"')
[void]$packageContentBuilder.AppendLine('                Arguments="/x [ProductCode]" />')
[void]$packageContentBuilder.AppendLine('      <RemoveFolder Id="CleanUpShortCut" On="uninstall" />')
[void]$packageContentBuilder.AppendLine('      <RegistryValue Root="HKCU" Key="Software\TWeight\RS232Bridge" Name="installed" Type="integer" Value="1" KeyPath="yes" />')
[void]$packageContentBuilder.AppendLine('    </Component>')
[void]$packageContentBuilder.AppendLine('  </Fragment>')
[void]$packageContentBuilder.AppendLine('')
[void]$packageContentBuilder.AppendLine('</Wix>')

$packageContent = $packageContentBuilder.ToString()

$packageWxs = Join-Path $WixBuildDir "Package.wxs"
$packageContent | Out-File -FilePath $packageWxs -Encoding UTF8

# Create a simple icon if not exists
$iconPath = Join-Path $InstallerDir "icon.ico"
if (-not (Test-Path $iconPath)) {
    Write-Host "Creating placeholder icon..." -ForegroundColor Yellow
    $icoHeader = [byte[]]@(0,0,1,0,1,0,1,1,0,0,1,0,24,0,48,0,0,0,22,0,0,0)
    $bmpHeader = [byte[]]@(40,0,0,0,1,0,0,0,2,0,0,0,1,0,24,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0)
    $pixelData = [byte[]]@(0,120,215,0,0,0,0,0)
    $icoData = $icoHeader + $bmpHeader + $pixelData
    [System.IO.File]::WriteAllBytes($iconPath, $icoData)
    Write-Host "Placeholder icon created" -ForegroundColor DarkGray
}

Write-Host "Building MSI installer..." -ForegroundColor Green

$msiName = "TWeightRS232Bridge-v$Version.msi"
$msiPath = Join-Path $OutputDir $msiName

try {
    Push-Location $WixBuildDir

    $buildArgs = @(
        "build",
        "-o", $msiPath,
        "-ext", "WixToolset.UI.wixext",
        "-d", "PublishDir=$PublishDir",
        "Package.wxs",
        "Files.wxs"
    )

    Write-Host "Running: wix $($buildArgs -join ' ')" -ForegroundColor DarkGray
    & wix @buildArgs

    if ($LASTEXITCODE -ne 0) {
        throw "WiX build failed with exit code $LASTEXITCODE"
    }

    Pop-Location

    if (Test-Path $msiPath) {
        $msiSize = [math]::Round((Get-Item $msiPath).Length / 1MB, 2)
        Write-Host ""
        Write-Host "MSI Build Successful" -ForegroundColor Green
        Write-Host "Output: $msiPath" -ForegroundColor Cyan
        Write-Host "Size: $msiSize MB" -ForegroundColor Cyan
    } else {
        throw "MSI file was not created"
    }
}
catch {
    Write-Host "Build failed: $_" -ForegroundColor Red
    Pop-Location -ErrorAction SilentlyContinue
    exit 1
}
finally {
    if (Test-Path $WixBuildDir) {
        Remove-Item -Path $WixBuildDir -Recurse -Force -ErrorAction SilentlyContinue
    }
}

Write-Host "Done" -ForegroundColor Green#!/usr/bin/env pwsh
<#
.SYNOPSIS
    Build MSI installer for TWeight RS232 Bridge using WiX Toolset v5

.DESCRIPTION
    This script builds a proper MSI installer package using WiX Toolset.
    It harvests all files from the publish directory and creates a complete installer.

.PARAMETER Version
    Version number (default: reads from version.json)

.PARAMETER Clean
    Clean output before building

.EXAMPLE
    .\Build-MSI.ps1
    
.EXAMPLE
    .\Build-MSI.ps1 -Version "1.0.6"
#>

param(
    [string]$Version = "",
    [switch]$Clean
)

$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $MyInvocation.MyCommand.Path
$PublishDir = Join-Path $Root "publish"
$InstallerDir = Join-Path $Root "installer"
$OutputDir = Join-Path $Root "output"

Write-Host ""
Write-Host "╔════════════════════════════════════════════════════════════════╗" -ForegroundColor Cyan
Write-Host "║                                                                ║" -ForegroundColor Cyan
Write-Host "║         TWeight RS232 Bridge - MSI Installer Builder          ║" -ForegroundColor Cyan
Write-Host "║                     Using WiX Toolset v5                       ║" -ForegroundColor Cyan
Write-Host "║                                                                ║" -ForegroundColor Cyan
Write-Host "╚════════════════════════════════════════════════════════════════╝" -ForegroundColor Cyan
Write-Host ""

# Check WiX installation
Write-Host "🔍 Checking WiX Toolset..." -ForegroundColor Green
$wixVersion = & wix --version 2>$null
if (-not $wixVersion) {
    Write-Host "❌ WiX Toolset not found! Installing..." -ForegroundColor Yellow
    dotnet tool install --global wix
    $wixVersion = & wix --version
}
Write-Host "   ✓ WiX Version: $wixVersion" -ForegroundColor DarkGray

# Install WiX extensions
Write-Host "📦 Installing WiX extensions..." -ForegroundColor Green
wix extension add WixToolset.UI.wixext/5.0.2 2>$null
wix extension add WixToolset.Firewall.wixext/5.0.2 2>$null
wix extension add WixToolset.Util.wixext/5.0.2 2>$null
Write-Host "   ✓ Extensions installed" -ForegroundColor DarkGray

# Get version
if (-not $Version) {
    $versionFile = Join-Path $Root "version.json"
    if (Test-Path $versionFile) {
        $versionInfo = Get-Content $versionFile | ConvertFrom-Json
        $Version = $versionInfo.version
    } else {
        $Version = "1.0.5"
    }
}
Write-Host "📋 Version: $Version" -ForegroundColor Green

# Ensure publish exists
if (-not (Test-Path $PublishDir)) {
    Write-Host "📦 Publishing application first..." -ForegroundColor Yellow
    Push-Location $Root
    dotnet publish src/TWeight.RS232Bridge.Service/TWeight.RS232Bridge.Service.csproj `
        -c Release -r win-x64 --self-contained -o $PublishDir
    Pop-Location
}

# Create output directory
if ($Clean -and (Test-Path $OutputDir)) {
    Remove-Item -Path $OutputDir -Recurse -Force
}
New-Item -ItemType Directory -Path $OutputDir -Force | Out-Null

# Create temporary WiX project directory
$WixBuildDir = Join-Path $Root "wix-build"
if (Test-Path $WixBuildDir) {
    Remove-Item -Path $WixBuildDir -Recurse -Force
}
New-Item -ItemType Directory -Path $WixBuildDir -Force | Out-Null

Write-Host "🔨 Generating file components..." -ForegroundColor Green

# Generate Files.wxs with all publish files
$filesContent = @"
<?xml version="1.0" encoding="UTF-8"?>
<Wix xmlns="http://wixtoolset.org/schemas/v4/wxs">
  <Fragment>
    <ComponentGroup Id="AllFiles" Directory="INSTALLFOLDER">
"@

$fileId = 0
$componentGuids = @{}

# Get all files from publish directory
$allFiles = Get-ChildItem -Path $PublishDir -Recurse -File

foreach ($file in $allFiles) {
    $fileId++
    $relativePath = $file.FullName.Substring($PublishDir.Length + 1)
    $componentId = "File_$fileId"
    $fileIdStr = "FileId_$fileId"
    $guid = [System.Guid]::NewGuid().ToString().ToUpper()
    
    # Escape special characters
    $escapedPath = $file.FullName.Replace("'", "''")
    
    $filesContent += @"

      <Component Id="$componentId" Guid="$guid">
        <File Id="$fileIdStr" Source="$escapedPath" KeyPath="yes" />
      </Component>
"@
}

$filesContent += @"

    </ComponentGroup>
  </Fragment>
</Wix>
"@

$filesWxs = Join-Path $WixBuildDir "Files.wxs"
$filesContent | Out-File -FilePath $filesWxs -Encoding UTF8

Write-Host "   ✓ Generated $($allFiles.Count) file components" -ForegroundColor DarkGray

# Create simplified main Package.wxs
$packageContent = @"
<?xml version="1.0" encoding="UTF-8"?>
<Wix xmlns="http://wixtoolset.org/schemas/v4/wxs"
     xmlns:ui="http://wixtoolset.org/schemas/v4/wxs/ui">

  <Package Name="TWeight RS232 Bridge"
           Manufacturer="TWeight"
           Version="$Version.0"
           UpgradeCode="6A8B9C0D-1E2F-3A4B-5C6D-7E8F9A0B1C2D"
           Scope="perMachine"
           InstallerVersion="500">

    <SummaryInformation Description="TWeight RS232 Bridge Windows Service"
                        Manufacturer="TWeight" />

    <MajorUpgrade DowngradeErrorMessage="A newer version of [ProductName] is already installed."
                  Schedule="afterInstallInitialize" />

    <MediaTemplate EmbedCab="yes" CompressionLevel="high" />

    <Feature Id="ProductFeature" Title="TWeight RS232 Bridge" Level="1">
      <ComponentGroupRef Id="AllFiles" />
      <ComponentRef Id="ServiceComponent" />
      <ComponentRef Id="ProgramMenuDir" />
    </Feature>

    <ui:WixUI Id="WixUI_InstallDir" InstallDirectory="INSTALLFOLDER" />
    <WixVariable Id="WixUILicenseRtf" Value="$InstallerDir\License.rtf" />

    <Icon Id="AppIcon" SourceFile="$InstallerDir\icon.ico" />
    <Property Id="ARPPRODUCTICON" Value="AppIcon" />
    <Property Id="ARPHELPLINK" Value="https://github.com/natthakhacha/Tweightv3" />

  </Package>

  <Fragment>
    <StandardDirectory Id="ProgramFiles64Folder">
      <Directory Id="ManufacturerFolder" Name="TWeight">
        <Directory Id="INSTALLFOLDER" Name="RS232Bridge">
          <Directory Id="LogsFolder" Name="logs" />
          <Directory Id="CertsFolder" Name="certs" />
        </Directory>
      </Directory>
    </StandardDirectory>

    <StandardDirectory Id="ProgramMenuFolder">
      <Directory Id="ApplicationProgramsFolder" Name="TWeight RS232 Bridge" />
    </StandardDirectory>
  </Fragment>

  <Fragment>
    <Component Id="ServiceComponent" Guid="1A2B3C4D-5E6F-7A8B-9C0D-1E2F3A4B5C6E" Directory="INSTALLFOLDER">
      <File Id="ServiceExe" Source="$PublishDir\TWeight.RS232Bridge.Service.exe" KeyPath="yes" />

      <ServiceInstall Id="ServiceInstaller"
                      Type="ownProcess"
                      Name="TWeightRS232Bridge"
                      DisplayName="TWeight RS232 Bridge"
                      Description="RS232 to WebSocket Bridge for TWeight weighing systems. Provides serial port access via WebSocket and REST API."
                      Start="auto"
                      Account="LocalSystem"
                      ErrorControl="normal" />

      <ServiceControl Id="ServiceControl"
                      Name="TWeightRS232Bridge"
                      Start="install"
                      Stop="both"
                      Remove="uninstall"
                      Wait="yes" />
    </Component>

    <Component Id="ProgramMenuDir" Guid="7A8B9C0D-2E3F-4A5B-6C7D-8E9F0A1B2C3E" Directory="ApplicationProgramsFolder">
      <Shortcut Id="UninstallShortcut"
                Name="Uninstall TWeight RS232 Bridge"
                Description="Uninstall TWeight RS232 Bridge"
                Target="[SystemFolder]msiexec.exe"
                Arguments="/x [ProductCode]" />
      <RemoveFolder Id="CleanUpShortCut" On="uninstall" />
      <RegistryValue Root="HKCU" Key="Software\TWeight\RS232Bridge" Name="installed" Type="integer" Value="1" KeyPath="yes" />
    </Component>
  </Fragment>

</Wix>
"@

$packageWxs = Join-Path $WixBuildDir "Package.wxs"
$packageContent | Out-File -FilePath $packageWxs -Encoding UTF8

# Create a simple icon if not exists
$iconPath = Join-Path $InstallerDir "icon.ico"
if (-not (Test-Path $iconPath)) {
    Write-Host "📦 Creating placeholder icon..." -ForegroundColor Yellow
    # Create a minimal valid ICO file (1x1 pixel)
    $icoHeader = [byte[]]@(0,0,1,0,1,0,1,1,0,0,1,0,24,0,48,0,0,0,22,0,0,0)
    $bmpHeader = [byte[]]@(40,0,0,0,1,0,0,0,2,0,0,0,1,0,24,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0)
    $pixelData = [byte[]]@(0,120,215,0,0,0,0,0)
    $icoData = $icoHeader + $bmpHeader + $pixelData
    [System.IO.File]::WriteAllBytes($iconPath, $icoData)
    Write-Host "   ✓ Created placeholder icon" -ForegroundColor DarkGray
}

Write-Host "🔨 Building MSI installer..." -ForegroundColor Green

# Build MSI
$msiName = "TWeightRS232Bridge-v$Version.msi"
$msiPath = Join-Path $OutputDir $msiName

try {
    Push-Location $WixBuildDir
    
    # Build with WiX
    $buildArgs = @(
        "build",
        "-o", $msiPath,
        "-ext", "WixToolset.UI.wixext",
        "-d", "PublishDir=$PublishDir",
        "Package.wxs",
        "Files.wxs"
    )
    
    Write-Host "   Running: wix $($buildArgs -join ' ')" -ForegroundColor DarkGray
    & wix @buildArgs
    
    if ($LASTEXITCODE -ne 0) {
        throw "WiX build failed with exit code $LASTEXITCODE"
    }
    
    Pop-Location
    
    if (Test-Path $msiPath) {
        $msiSize = [math]::Round((Get-Item $msiPath).Length / 1MB, 2)
        Write-Host ""
        Write-Host "╔════════════════════════════════════════════════════════════════╗" -ForegroundColor Green
        Write-Host "║                   MSI Build Successful! ✅                     ║" -ForegroundColor Green
        Write-Host "╚════════════════════════════════════════════════════════════════╝" -ForegroundColor Green
        Write-Host ""
        Write-Host "📦 Output: $msiPath" -ForegroundColor Cyan
        Write-Host "📊 Size: $msiSize MB" -ForegroundColor Cyan
        Write-Host ""
        Write-Host "🚀 Installation:" -ForegroundColor Yellow
        Write-Host "   Double-click the MSI file, or run:" -ForegroundColor Gray
        Write-Host "   msiexec /i `"$msiName`"" -ForegroundColor White
        Write-Host ""
        Write-Host "🔧 Silent Installation:" -ForegroundColor Yellow
        Write-Host "   msiexec /i `"$msiName`" /qn" -ForegroundColor White
        Write-Host ""
    } else {
        throw "MSI file was not created"
    }
}
catch {
    Write-Host "❌ Build failed: $_" -ForegroundColor Red
    Pop-Location -ErrorAction SilentlyContinue
    exit 1
}
finally {
    # Cleanup
    if (Test-Path $WixBuildDir) {
        Remove-Item -Path $WixBuildDir -Recurse -Force -ErrorAction SilentlyContinue
    }
}

#>
