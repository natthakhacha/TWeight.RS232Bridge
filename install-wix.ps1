#!/usr/bin/env pwsh
<#
.SYNOPSIS
    Automated installer for WiX Toolset v4 on Windows
    
.DESCRIPTION
    Downloads and installs WiX Toolset v4 with all required components.
    Adds WiX tools to system PATH automatically.
    
.PARAMETER Help
    Display help information
    
.EXAMPLE
    .\install-wix.ps1
    
.NOTES
    Requires Administrator privileges
    Requires internet connection to download WiX Toolset
#>

param(
    [switch]$Help
)

# Colors for output
$colors = @{
    Reset = "`e[0m"
    Bold = "`e[1m"
    Red = "`e[31m"
    Green = "`e[32m"
    Yellow = "`e[33m"
    Blue = "`e[34m"
}

function Write-Color {
    param(
        [string]$Message,
        [string]$Color = "Reset"
    )
    Write-Host "$($colors[$Color])$Message$($colors.Reset)"
}

function Show-Help {
    Write-Color "TWeight RS232 Bridge - WiX Toolset v4 Installer" "Bold"
    Write-Color "================================================" "Blue"
    Write-Host @"
SYNOPSIS
    Automated installer for WiX Toolset v4

DESCRIPTION
    This script:
    1. Checks if WiX Toolset v4 is already installed
    2. Downloads WiX Toolset v4 installer
    3. Installs WiX Toolset with all components
    4. Verifies installation and PATH configuration
    5. Adds WiX tools to system environment PATH

USAGE
    .\install-wix.ps1              # Install WiX Toolset v4
    .\install-wix.ps1 -Help        # Show this help

REQUIREMENTS
    - Windows 10 or later
    - Administrator privileges
    - Internet connection
    - ~500 MB disk space

DOWNLOAD SOURCE
    https://github.com/wixtoolset/wix4/releases

INSTALLATION LOCATION
    Default: C:\Program Files (x86)\WiX Toolset v4.0\

NOTES
    - Administrator privileges are required
    - A system restart may be needed after installation
    - After installation, restart PowerShell to use wix tools

"@
    exit 0
}

if ($Help) { Show-Help }

# Check if running as Administrator
$isAdmin = ([System.Security.Principal.WindowsIdentity]::GetCurrent()).Groups -contains 'S-1-5-32-544'
if (-not $isAdmin) {
    Write-Color "❌ ERROR: This script requires Administrator privileges!" "Red"
    Write-Host "Please run PowerShell as Administrator and try again."
    exit 1
}

Write-Color "`n🔧 TWeight RS232 Bridge - WiX Toolset v4 Installer" "Bold"
Write-Color "=" * 60 "Blue"

# Step 1: Check if WiX is already installed
Write-Host "`n📋 Checking for existing WiX Toolset installation..."
$wixPath = "C:\Program Files (x86)\WiX Toolset v4.0"
$wixTools = @("heat.exe", "candle.exe", "light.exe")
$existingTools = @()

foreach ($tool in $wixTools) {
    $command = Get-Command $tool -ErrorAction SilentlyContinue
    if ($command) {
        $existingTools += $tool
        Write-Color "   ✅ Found: $($command.Source)" "Green"
    }
}

if ($existingTools.Count -eq $wixTools.Count) {
    Write-Color "   ✅ WiX Toolset v4 is already installed and in PATH!" "Green"
    Write-Host "`nVerification:"
    foreach ($tool in $wixTools) {
        $command = Get-Command $tool -ErrorAction SilentlyContinue
        if ($command) {
            Write-Host "   $tool → $($command.Source)"
        }
    }
    Write-Color "`n✨ Installation already complete. No action needed." "Green"
    exit 0
}

# Step 2: Determine download URL
Write-Host "`n📥 Fetching WiX Toolset v4 download information..."

try {
    # Get latest WiX v4 release from GitHub
    $releases = Invoke-RestMethod -Uri "https://api.github.com/repos/wixtoolset/wix4/releases?per_page=5" -ErrorAction Stop
    
    # Find the latest release with .exe installer
    $latestRelease = $releases | Where-Object { 
        $_.assets | Where-Object { $_.name -match "wix.*\.exe$" }
    } | Select-Object -First 1
    
    if (-not $latestRelease) {
        throw "No .exe installer found in recent releases"
    }
    
    $installerAsset = $latestRelease.assets | Where-Object { $_.name -match "wix.*\.exe$" } | Select-Object -First 1
    $downloadUrl = $installerAsset.browser_download_url
    $installerName = $installerAsset.name
    $version = $latestRelease.tag_name
    
    Write-Color "   ✅ Found: WiX Toolset $version" "Green"
    Write-Color "   📦 Installer: $installerName" "Green"
    Write-Color "   📍 Size: ~$([math]::Round($installerAsset.size / 1MB)) MB" "Green"
}
catch {
    Write-Color "   ⚠️  Could not fetch from GitHub API (rate limit or network issue)" "Yellow"
    Write-Color "   📍 Using alternative download method..." "Yellow"
    
    # Fallback to direct WiX download
    $downloadUrl = "https://github.com/wixtoolset/wix4/releases/download/v4.0.6/wix40.exe"
    $installerName = "wix40.exe"
    $version = "v4.0.6"
    
    Write-Color "   ✅ Fallback: WiX Toolset $version" "Green"
}

# Step 3: Download installer
Write-Host "`n📥 Downloading WiX Toolset installer..."
$tempDir = [System.IO.Path]::GetTempPath()
$installerPath = Join-Path $tempDir $installerName

if (Test-Path $installerPath) {
    Write-Color "   ℹ️  Using cached installer: $installerPath" "Yellow"
}
else {
    try {
        Write-Host "   Downloading from: $downloadUrl"
        Write-Host "   Saving to: $installerPath"
        
        # Download with progress
        $progressPreference = 'Continue'
        Invoke-WebRequest -Uri $downloadUrl -OutFile $installerPath -ErrorAction Stop
        
        $fileSize = [math]::Round((Get-Item $installerPath).Length / 1MB, 2)
        Write-Color "   ✅ Downloaded: $fileSize MB" "Green"
    }
    catch {
        Write-Color "   ❌ Download failed: $_" "Red"
        Write-Host "`nTroubleshooting:"
        Write-Host "  1. Check your internet connection"
        Write-Host "  2. Try manual download from: https://wixtoolset.org/docs/wix4/"
        Write-Host "  3. Run the installer manually"
        exit 1
    }
}

# Step 4: Install WiX Toolset
Write-Host "`n📦 Installing WiX Toolset v4..."
Write-Host "   (This may take 2-5 minutes...)"

try {
    $process = Start-Process -FilePath $installerPath -ArgumentList "/install /quiet" -Wait -PassThru
    
    if ($process.ExitCode -eq 0) {
        Write-Color "   ✅ Installation completed successfully!" "Green"
    }
    else {
        Write-Color "   ⚠️  Installation exited with code: $($process.ExitCode)" "Yellow"
        Write-Host "   (This may still be successful if components were installed)"
    }
}
catch {
    Write-Color "   ❌ Installation failed: $_" "Red"
    exit 1
}

# Step 5: Verify installation
Write-Host "`n🔍 Verifying WiX Toolset installation..."

# Check directory exists
if (Test-Path $wixPath) {
    Write-Color "   ✅ WiX directory exists: $wixPath" "Green"
}
else {
    Write-Color "   ⚠️  WiX directory not found at: $wixPath" "Yellow"
}

# Check tools exist in expected location
$toolsFound = 0
$wixBinPath = Join-Path $wixPath "bin"

if (Test-Path $wixBinPath) {
    foreach ($tool in $wixTools) {
        $toolPath = Join-Path $wixBinPath $tool
        if (Test-Path $toolPath) {
            Write-Color "   ✅ Found: $toolPath" "Green"
            $toolsFound++
        }
        else {
            Write-Color "   ⚠️  Missing: $toolPath" "Yellow"
        }
    }
}

# Step 6: Add to PATH if needed
Write-Host "`n🔗 Configuring system PATH..."

$currentPath = [System.Environment]::GetEnvironmentVariable("PATH", "Machine")
if ($currentPath -like "*$wixPath*") {
    Write-Color "   ✅ WiX path already in system PATH" "Green"
}
else {
    Write-Host "   Adding WiX to system PATH..."
    try {
        $newPath = "$wixBinPath;$currentPath"
        [System.Environment]::SetEnvironmentVariable("PATH", $newPath, "Machine")
        Write-Color "   ✅ PATH updated successfully!" "Green"
    }
    catch {
        Write-Color "   ⚠️  Could not update PATH: $_" "Yellow"
        Write-Host "   You may need to manually add: $wixBinPath to your PATH"
    }
}

# Step 7: Final verification after PATH update
Write-Host "`n🔍 Final verification..."
$shell = New-Object -ComObject WScript.Shell
$envSys = $shell.Environment("SYSTEM")
$updatedPath = $envSys.Item("PATH")

foreach ($tool in $wixTools) {
    # Try to find in updated path
    $toolFound = $false
    foreach ($pathDir in $updatedPath -split ";") {
        if (Test-Path (Join-Path $pathDir $tool)) {
            Write-Color "   ✅ Verified: $tool" "Green"
            $toolFound = $true
            break
        }
    }
    
    if (-not $toolFound) {
        Write-Color "   ⚠️  Could not verify: $tool (check PATH)" "Yellow"
    }
}

# Step 8: Cleanup
Write-Host "`n🧹 Cleaning up..."
if (Test-Path $installerPath) {
    Remove-Item $installerPath -Force -ErrorAction SilentlyContinue
    Write-Color "   ✅ Removed temporary installer" "Green"
}

# Final message
Write-Color "`n✨ WiX Toolset v4 installation complete!" "Green"
Write-Color "=" * 60 "Blue"

Write-Host @"
📋 Next Steps:

1. Restart PowerShell (required for PATH changes to take effect)
   Close this window and open a new PowerShell as Administrator

2. Verify installation in new PowerShell:
   Get-Command heat.exe, candle.exe, light.exe

3. Run the initialization again:
   cd "C:\Users\KHACHA\source\repos\natthakhacha\Tweightv3\TWeight.RS232Bridge"
   pwsh -ExecutionPolicy Bypass -File init-installer.ps1 -Install

4. Build the MSI:
   pwsh -ExecutionPolicy Bypass -File build-installer.ps1

📚 Documentation:
   - Setup Guide: SETUP_REQUIREMENTS.md
   - Build Plan: WINDOWS_SERVICE_MSI_PLAN.md
   - Quick Start: QUICK_START.md

"@

Write-Color "Press any key to exit..." "Blue"
[System.Console]::ReadKey($true) | Out-Null
