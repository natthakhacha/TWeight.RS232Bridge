#!/usr/bin/env pwsh
<#
.SYNOPSIS
    Build TWeight RS232 Bridge Installer Package (No WiX Required)
    
.DESCRIPTION
    Creates a complete installer package using PowerShell.
    Does not require WiX Toolset - creates ZIP + PowerShell installer.
    
.PARAMETER NoVersionBump
    Don't increment version
    
.PARAMETER Clean
    Clean before build
    
.EXAMPLE
    .\Build-Installer-Simple.ps1
    
.EXAMPLE
    .\Build-Installer-Simple.ps1 -NoVersionBump
#>

param(
    [switch]$NoVersionBump,
    [switch]$Clean,
    [switch]$Help
)

if ($Help) {
    Get-Help $MyInvocation.MyCommand.Path -Detailed
    exit 0
}

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$publishDir = Join-Path $root "publish"
$outputDir = Join-Path $root "output"
$srcDir = Join-Path $root "src\TWeight.RS232Bridge.Service"

Write-Host ""
Write-Host "╔════════════════════════════════════════════════════════════════╗" -ForegroundColor Cyan
Write-Host "║                                                                ║" -ForegroundColor Cyan
Write-Host "║         TWeight RS232 Bridge - Installer Builder              ║" -ForegroundColor Cyan
Write-Host "║              (No WiX Required - PowerShell Based)              ║" -ForegroundColor Cyan
Write-Host "║                                                                ║" -ForegroundColor Cyan
Write-Host "╚════════════════════════════════════════════════════════════════╝" -ForegroundColor Cyan
Write-Host ""

# ===============================================
# Step 1: Update Version (Optional)
# ===============================================
if (-not $NoVersionBump) {
    Write-Host "📦 Step 1: Updating Version..." -ForegroundColor Green
    $versionScript = Join-Path $root "scripts\version.ps1"
    if (Test-Path $versionScript) {
        & $versionScript -Patch
    }
} else {
    Write-Host "📦 Step 1: Keeping current version..." -ForegroundColor Green
}

# Get version from version.json
$versionFile = Join-Path $root "version.json"
$versionData = Get-Content $versionFile | ConvertFrom-Json
$buildVersion = $versionData.version
$buildNumber = $versionData.build

Write-Host "   Version: $buildVersion (Build #$buildNumber)" -ForegroundColor Gray

# ===============================================
# Step 2: Clean (Optional)
# ===============================================
if ($Clean) {
    Write-Host "`n🧹 Step 2: Cleaning..." -ForegroundColor Green
    if (Test-Path $publishDir) { Remove-Item -Recurse -Force $publishDir }
    if (Test-Path $outputDir) { Remove-Item -Recurse -Force $outputDir }
    Write-Host "   ✓ Cleaned publish and output directories" -ForegroundColor Gray
} else {
    Write-Host "`n🧹 Step 2: Skipping clean..." -ForegroundColor Gray
}

# ===============================================
# Step 3: Publish .NET Application
# ===============================================
Write-Host "`n📦 Step 3: Publishing .NET Application..." -ForegroundColor Green

$csprojPath = Join-Path $srcDir "TWeight.RS232Bridge.Service.csproj"
if (-not (Test-Path $csprojPath)) {
    Write-Error "❌ Project file not found: $csprojPath"
    exit 1
}

# Ensure output directories exist
New-Item -ItemType Directory -Path $publishDir -Force | Out-Null
New-Item -ItemType Directory -Path $outputDir -Force | Out-Null

# Publish with self-contained runtime
dotnet publish $csprojPath `
    --configuration Release `
    --runtime win-x64 `
    --self-contained true `
    --output $publishDir `
    -p:PublishSingleFile=false `
    -p:PublishTrimmed=false

if ($LASTEXITCODE -ne 0) {
    Write-Error "❌ dotnet publish failed"
    exit 1
}

$publishSize = [math]::Round((Get-ChildItem $publishDir -Recurse | Measure-Object -Property Length -Sum).Sum / 1MB, 2)
Write-Host "   ✓ Published: $publishSize MB" -ForegroundColor Green

# ===============================================
# Step 4: Copy Additional Files
# ===============================================
Write-Host "`n📁 Step 4: Copying additional files..." -ForegroundColor Green

# Copy certs directory
$certsDir = Join-Path $root "certs"
if (Test-Path $certsDir) {
    Copy-Item -Path $certsDir -Destination (Join-Path $publishDir "certs") -Recurse -Force
    Write-Host "   ✓ Copied certificates" -ForegroundColor Gray
}

# Copy Install-Service.ps1
$installScript = Join-Path $root "Install-Service.ps1"
if (Test-Path $installScript) {
    Copy-Item -Path $installScript -Destination $publishDir -Force
    Write-Host "   ✓ Copied Install-Service.ps1" -ForegroundColor Gray
}

# Copy README
$readme = Join-Path $root "README.md"
if (Test-Path $readme) {
    Copy-Item -Path $readme -Destination $publishDir -Force
    Write-Host "   ✓ Copied README.md" -ForegroundColor Gray
}

# Copy version.json
Copy-Item -Path $versionFile -Destination $publishDir -Force
Write-Host "   ✓ Copied version.json" -ForegroundColor Gray

# ===============================================
# Step 5: Create Self-Extracting Installer Script
# ===============================================
Write-Host "`n📝 Step 5: Creating installer wrapper..." -ForegroundColor Green

$installerScript = @"
#!/usr/bin/env pwsh
<#
.SYNOPSIS
    TWeight RS232 Bridge Installer v$buildVersion
    
.DESCRIPTION
    Self-extracting installer for TWeight RS232 Bridge Windows Service.
    Extracts files and runs Install-Service.ps1 automatically.
    
.PARAMETER ExtractOnly
    Extract files without installing

.PARAMETER InstallPath
    Custom installation path (default: C:\Program Files\TWeight\RS232Bridge)
    
.EXAMPLE
    .\TWeightRS232Bridge-v$buildVersion-Setup.ps1
    
.EXAMPLE
    .\TWeightRS232Bridge-v$buildVersion-Setup.ps1 -InstallPath "D:\Services\RS232Bridge"
#>

param(
    [string]`$InstallPath = "C:\Program Files\TWeight\RS232Bridge",
    [switch]`$ExtractOnly,
    [switch]`$Help
)

if (`$Help) {
    Get-Help `$MyInvocation.MyCommand.Path -Detailed
    exit 0
}

Write-Host ""
Write-Host "╔════════════════════════════════════════════════════════════════╗" -ForegroundColor Cyan
Write-Host "║                                                                ║" -ForegroundColor Cyan
Write-Host "║         TWeight RS232 Bridge v$buildVersion Installer          ║" -ForegroundColor Cyan
Write-Host "║                                                                ║" -ForegroundColor Cyan
Write-Host "╚════════════════════════════════════════════════════════════════╝" -ForegroundColor Cyan
Write-Host ""

# Check for Administrator privileges
`$isAdmin = ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not `$isAdmin -and -not `$ExtractOnly) {
    Write-Host "❌ ERROR: This installer requires Administrator privileges!" -ForegroundColor Red
    Write-Host "Please run PowerShell as Administrator and try again." -ForegroundColor Yellow
    exit 1
}

# Find the ZIP file (should be in same directory as this script)
`$scriptDir = Split-Path -Parent `$MyInvocation.MyCommand.Path
`$zipFile = Join-Path `$scriptDir "TWeightRS232Bridge-v$buildVersion.zip"

if (-not (Test-Path `$zipFile)) {
    Write-Host "❌ ERROR: Package file not found: `$zipFile" -ForegroundColor Red
    exit 1
}

Write-Host "📦 Package: TWeightRS232Bridge-v$buildVersion.zip" -ForegroundColor Gray
Write-Host "📁 Install Path: `$InstallPath" -ForegroundColor Gray
Write-Host ""

if (`$ExtractOnly) {
    # Extract only
    Write-Host "📂 Extracting files..." -ForegroundColor Green
    `$extractDir = Join-Path `$scriptDir "TWeightRS232Bridge-v$buildVersion"
    Expand-Archive -Path `$zipFile -DestinationPath `$extractDir -Force
    Write-Host "✅ Extracted to: `$extractDir" -ForegroundColor Green
    exit 0
}

# Extract and install
Write-Host "📂 Extracting files..." -ForegroundColor Green
`$tempDir = Join-Path `$env:TEMP "TWeightRS232Bridge-Install-`$(Get-Random)"
New-Item -ItemType Directory -Path `$tempDir -Force | Out-Null
Expand-Archive -Path `$zipFile -DestinationPath `$tempDir -Force

# Run installation
Write-Host "🔧 Running installation..." -ForegroundColor Green
`$installScript = Join-Path `$tempDir "Install-Service.ps1"
if (Test-Path `$installScript) {
    Push-Location `$tempDir
    & `$installScript -InstallPath `$InstallPath
    Pop-Location
} else {
    # Manual installation if Install-Service.ps1 not found
    Write-Host "📁 Copying files to `$InstallPath..." -ForegroundColor Green
    
    # Create install directory
    New-Item -ItemType Directory -Path `$InstallPath -Force | Out-Null
    
    # Copy all files
    Get-ChildItem -Path `$tempDir -Recurse | ForEach-Object {
        `$relativePath = `$_.FullName.Substring(`$tempDir.Length + 1)
        `$destPath = Join-Path `$InstallPath `$relativePath
        
        if (`$_.PSIsContainer) {
            New-Item -ItemType Directory -Path `$destPath -Force | Out-Null
        } else {
            `$destDir = Split-Path `$destPath -Parent
            if (-not (Test-Path `$destDir)) {
                New-Item -ItemType Directory -Path `$destDir -Force | Out-Null
            }
            Copy-Item -Path `$_.FullName -Destination `$destPath -Force
        }
    }
    
    # Register service manually
    `$exePath = Join-Path `$InstallPath "TWeight.RS232Bridge.Service.exe"
    if (Test-Path `$exePath) {
        Write-Host "🔧 Registering Windows Service..." -ForegroundColor Green
        sc.exe create TWeightRS232Bridge binPath= "`"`$exePath`"" DisplayName= "TWeight RS232 Bridge" start= auto | Out-Null
        sc.exe description TWeightRS232Bridge "RS232 to WebSocket Bridge for TWeight weighing systems" | Out-Null
        
        # Configure firewall
        Write-Host "🔥 Configuring firewall..." -ForegroundColor Green
        New-NetFirewallRule -DisplayName "TWeight RS232 Bridge HTTP" -Direction Inbound -Protocol TCP -LocalPort 5080 -Action Allow -ErrorAction SilentlyContinue | Out-Null
        New-NetFirewallRule -DisplayName "TWeight RS232 Bridge HTTPS" -Direction Inbound -Protocol TCP -LocalPort 5443 -Action Allow -ErrorAction SilentlyContinue | Out-Null
        
        # Start service
        Write-Host "▶️  Starting service..." -ForegroundColor Green
        Start-Service TWeightRS232Bridge -ErrorAction SilentlyContinue
    }
}

# Cleanup
Remove-Item -Path `$tempDir -Recurse -Force -ErrorAction SilentlyContinue

Write-Host ""
Write-Host "✅ Installation complete!" -ForegroundColor Green
Write-Host ""
Write-Host "🌐 Access Points:" -ForegroundColor Cyan
Write-Host "   HTTP:      http://localhost:5080"
Write-Host "   HTTPS:     https://localhost:5443"
Write-Host "   WebSocket: ws://localhost:5080/ws"
Write-Host "   Swagger:   http://localhost:5080/swagger"
Write-Host ""
Write-Host "🔧 Service Commands:" -ForegroundColor Cyan
Write-Host "   Status:   Get-Service TWeightRS232Bridge"
Write-Host "   Start:    Start-Service TWeightRS232Bridge"
Write-Host "   Stop:     Stop-Service TWeightRS232Bridge"
Write-Host ""
"@

# Save installer script
$installerPath = Join-Path $outputDir "TWeightRS232Bridge-v$buildVersion-Setup.ps1"
$installerScript | Out-File -FilePath $installerPath -Encoding utf8
Write-Host "   ✓ Created: TWeightRS232Bridge-v$buildVersion-Setup.ps1" -ForegroundColor Gray

# ===============================================
# Step 6: Create ZIP Package
# ===============================================
Write-Host "`n📦 Step 6: Creating ZIP package..." -ForegroundColor Green

$zipPath = Join-Path $outputDir "TWeightRS232Bridge-v$buildVersion.zip"

# Remove old ZIP if exists
if (Test-Path $zipPath) {
    Remove-Item $zipPath -Force
}

# Create ZIP
Compress-Archive -Path "$publishDir\*" -DestinationPath $zipPath -Force

$zipSize = [math]::Round((Get-Item $zipPath).Length / 1MB, 2)
Write-Host "   ✓ Created: TWeightRS232Bridge-v$buildVersion.zip ($zipSize MB)" -ForegroundColor Green

# ===============================================
# Step 7: Create Quick Install Script
# ===============================================
Write-Host "`n📝 Step 7: Creating quick install script..." -ForegroundColor Green

$quickInstall = @"
@echo off
REM TWeight RS232 Bridge v$buildVersion - Quick Installer
REM Run this as Administrator

echo.
echo ========================================
echo  TWeight RS232 Bridge v$buildVersion
echo  Quick Installer
echo ========================================
echo.

REM Check for admin privileges
net session >nul 2>&1
if %errorlevel% neq 0 (
    echo ERROR: Please run this as Administrator!
    echo Right-click and select "Run as administrator"
    pause
    exit /b 1
)

echo Starting installation...
powershell -ExecutionPolicy Bypass -File "%~dp0TWeightRS232Bridge-v$buildVersion-Setup.ps1"

echo.
pause
"@

$quickInstallPath = Join-Path $outputDir "Install-TWeight.bat"
$quickInstall | Out-File -FilePath $quickInstallPath -Encoding ascii
Write-Host "   ✓ Created: Install-TWeight.bat" -ForegroundColor Gray

# ===============================================
# Step 8: Generate Build Report
# ===============================================
Write-Host "`n" + ("=" * 70) -ForegroundColor Green
Write-Host "✨ Build Completed Successfully!" -ForegroundColor Green
Write-Host ("=" * 70) -ForegroundColor Green

$reportContent = @"

╔════════════════════════════════════════════════════════════════╗
║               BUILD REPORT - TWeight RS232 Bridge              ║
╚════════════════════════════════════════════════════════════════╝

📊 VERSION INFO
────────────────────────────────────────────────────────────────
   Version:      $buildVersion
   Build:        #$buildNumber
   Date:         $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')
   Framework:    .NET 8.0 (Self-contained)
   Platform:     Windows x64

📦 OUTPUT FILES
────────────────────────────────────────────────────────────────
   📁 output/
   ├── TWeightRS232Bridge-v$buildVersion.zip ($zipSize MB)
   ├── TWeightRS232Bridge-v$buildVersion-Setup.ps1
   └── Install-TWeight.bat

🚀 INSTALLATION OPTIONS
────────────────────────────────────────────────────────────────

   Option 1: PowerShell Installer (Recommended)
   ─────────────────────────────────────────────
   1. Open PowerShell as Administrator
   2. Navigate to output directory
   3. Run: .\TWeightRS232Bridge-v$buildVersion-Setup.ps1

   Option 2: Batch File
   ─────────────────────────────────────────────
   1. Right-click Install-TWeight.bat
   2. Select "Run as administrator"

   Option 3: Manual Installation
   ─────────────────────────────────────────────
   1. Extract TWeightRS232Bridge-v$buildVersion.zip to destination
   2. Run Install-Service.ps1 as Administrator

📋 INCLUDED COMPONENTS
────────────────────────────────────────────────────────────────
   ✓ TWeight.RS232Bridge.Service.exe (Windows Service)
   ✓ .NET 8.0 Runtime (no external dependency)
   ✓ Install-Service.ps1 (service installer)
   ✓ SSL Certificate scripts
   ✓ Web UI files
   ✓ Configuration files
   ✓ Documentation

🔧 POST-INSTALLATION
────────────────────────────────────────────────────────────────
   Check service:  Get-Service TWeightRS232Bridge
   Start service:  Start-Service TWeightRS232Bridge
   Stop service:   Stop-Service TWeightRS232Bridge
   View logs:      C:\Program Files\TWeight\RS232Bridge\logs

🌐 ACCESS POINTS
────────────────────────────────────────────────────────────────
   HTTP:      http://localhost:5080
   HTTPS:     https://localhost:5443
   WebSocket: ws://localhost:5080/ws
   Swagger:   http://localhost:5080/swagger

════════════════════════════════════════════════════════════════

"@

Write-Host $reportContent -ForegroundColor Cyan

# Save report
$reportPath = Join-Path $outputDir "BUILD_REPORT.txt"
$reportContent | Out-File -FilePath $reportPath -Encoding utf8
Write-Host "📄 Report saved: BUILD_REPORT.txt" -ForegroundColor Gray

Write-Host ""
Write-Host "🎉 Ready to distribute!" -ForegroundColor Green
Write-Host ""
Write-Host "📁 Output directory: $outputDir" -ForegroundColor Yellow
Write-Host ""

exit 0
