#!/usr/bin/env pwsh
# Build TWeight RS232 Bridge MSI Installer with Auto-Version Management

param(
    [string]$Configuration = "Release",
    [string]$Version,           # Explicit version (format: X.Y.Z)
    [switch]$Major,             # Increment MAJOR version
    [switch]$Minor,             # Increment MINOR version
    [switch]$Patch,             # Increment PATCH version (default)
    [switch]$NoVersionBump,     # Keep current version
    [string]$Message,           # Changelog message
    [switch]$Clean = $false,    # Clean before build
    [switch]$SkipCertificate,   # Skip SSL certificate generation
    [switch]$Sign,              # Sign MSI (requires certificate)
    [string]$SignCertPath,      # Path to code signing certificate
    [string]$SignCertPassword,  # Certificate password
    [switch]$Help               # Show help
)

if ($Help) {
    @"
🚀 TWeight RS232 Bridge MSI Installer Builder

USAGE:
  .\build-installer.ps1 [OPTIONS]

OPTIONS:
  -Version <X.Y.Z>           Set explicit version number
  -Major                     Increment MAJOR version (X.y.z -> (X+1).0.0)
  -Minor                     Increment MINOR version (x.Y.z -> x.(Y+1).0)
  -Patch                     Increment PATCH version (x.y.Z -> x.y.(Z+1)) [DEFAULT]
  -NoVersionBump             Keep current version, only update build number
  -Message <text>            Add changelog message
  -Clean                     Clean publish directory before build
  -SkipCertificate           Skip SSL certificate generation
  -Sign                      Sign MSI with code signing certificate
  -SignCertPath <path>       Path to .pfx certificate file
  -SignCertPassword <pwd>    Certificate password
  -Help                      Show this help message

EXAMPLES:
  .\build-installer.ps1                      # Build with auto PATCH increment
  .\build-installer.ps1 -Minor                # Increment MINOR version
  .\build-installer.ps1 -Version "1.2.0"     # Set explicit version
  .\build-installer.ps1 -NoVersionBump       # Keep version, update build
  .\build-installer.ps1 -Clean -Minor -Sign  # Full build with signing

For more info, see: WINDOWS_SERVICE_MSI_PLAN.md
"@
    exit 0
}

$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$publishDir = Join-Path $root "publish"
$installerDir = Join-Path $root "installer"
$outputDir = Join-Path $root "output"
$versionScript = Join-Path $root "scripts\version.ps1"

Write-Host "🚀 Building TWeight RS232 Bridge Installer" -ForegroundColor Cyan
Write-Host "=" * 70

# ===============================================
# Step 0: Update Version
# ===============================================
Write-Host "`n📦 Step 0: Updating Version Information..." -ForegroundColor Green

if ($NoVersionBump) {
    Write-Host "   ℹ️  Keeping current version (NoVersionBump specified)" -ForegroundColor Yellow
} else {
    $versionArgs = @()
    if ($Version) { $versionArgs += "-Version", $Version }
    if ($Major) { $versionArgs += "-Major" }
    if ($Minor) { $versionArgs += "-Minor" }
    if ($Patch -and -not $Major -and -not $Minor) { $versionArgs += "-Patch" }
    if ($Message) { $versionArgs += "-Message", $Message }
    
    # Default to Patch if no version action specified
    if (-not $Version -and -not $Major -and -not $Minor -and -not $Patch) {
        $versionArgs += "-Patch"
    }

    try {
        & $versionScript @versionArgs
        if ($LASTEXITCODE -ne 0) {
            throw "Version update failed"
        }
    }
    catch {
        Write-Error "❌ Version update failed: $_"
        exit 1
    }
}

# Get new version from version.json
$versionFile = Join-Path $root "version.json"
$versionData = Get-Content $versionFile | ConvertFrom-Json
$buildVersion = $versionData.version
$buildNumber = $versionData.build

Write-Host "`n✅ Version set to: $buildVersion (Build #$buildNumber)" -ForegroundColor Green

# ===============================================
# Step 1: Clean (if requested)
# ===============================================
if ($Clean -and (Test-Path $publishDir)) {
    Write-Host "`n🧹 Step 1: Cleaning previous build..." -ForegroundColor Yellow
    Remove-Item $publishDir -Recurse -Force
    Remove-Item $outputDir -Recurse -Force -ErrorAction SilentlyContinue
}

# ===============================================
# Step 2: Publish .NET Application (Self-contained)
# ===============================================
Write-Host "`n📦 Step 2: Publishing .NET Application (Self-contained)..." -ForegroundColor Green
Push-Location (Join-Path $root "src\TWeight.RS232Bridge.Service")
try {
    dotnet publish `
        -c $Configuration `
        -r win-x64 `
        --self-contained true `
        -p:PublishSingleFile=false `
        -p:PublishTrimmed=false `
        -p:Version=$buildVersion `
        -p:AssemblyVersion="$buildVersion.0" `
        -p:FileVersion="$buildVersion.0" `
        -p:InformationalVersion="$buildVersion (Build #$buildNumber)" `
        -o $publishDir `
        /p:DebugType=None `
        /p:DebugSymbols=false
    
    if ($LASTEXITCODE -ne 0) {
        throw "dotnet publish failed with exit code $LASTEXITCODE"
    }
    
    Write-Host "✅ Publish completed: $publishDir" -ForegroundColor Green
    
    # Show publish size
    $publishSize = (Get-ChildItem -Path $publishDir -Recurse | Measure-Object -Property Length -Sum).Sum / 1MB
    Write-Host "   Size: $([math]::Round($publishSize, 2)) MB" -ForegroundColor Gray
}
finally {
    Pop-Location
}

# ===============================================
# Step 3: Copy Additional Files
# ===============================================
Write-Host "`n📁 Step 3: Copying additional files..." -ForegroundColor Green

$itemsToCopy = @(
    @{ Source = (Join-Path $root "certs"); Dest = "certs"; Name = "certificates" }
    @{ Source = (Join-Path $root "scripts"); Dest = "scripts"; Name = "scripts" }
    @{ Source = (Join-Path $root "src\TWeight.RS232Bridge.Service\wwwroot"); Dest = "wwwroot"; Name = "web files" }
    @{ Source = (Join-Path $root "README.md"); Dest = "README.md"; Name = "README" }
    @{ Source = (Join-Path $root "CHANGELOG.md"); Dest = "CHANGELOG.md"; Name = "CHANGELOG" }
)

foreach ($item in $itemsToCopy) {
    if (Test-Path $item.Source) {
        if ((Get-Item $item.Source) -is [System.IO.DirectoryInfo]) {
            Copy-Item $item.Source -Destination (Join-Path $publishDir $item.Dest) -Recurse -Force
        }
        else {
            Copy-Item $item.Source -Destination (Join-Path $publishDir $item.Dest) -Force
        }
        Write-Host "  ✓ Copied $($item.Name)" -ForegroundColor Gray
    }
}

# Copy version.json
Copy-Item $versionFile -Destination (Join-Path $publishDir "version.json") -Force
Write-Host "  ✓ Copied version information" -ForegroundColor Gray

# ===============================================
# Step 4: Generate SSL Certificate (if needed)
# ===============================================
if (-not $SkipCertificate) {
    Write-Host "`n🔐 Step 4: Generating SSL Certificate..." -ForegroundColor Green
    $certScript = Join-Path $root "certs\install-cert.ps1"
    if (Test-Path $certScript) {
        try {
            & $certScript
            Write-Host "✅ SSL Certificate ready" -ForegroundColor Green
        }
        catch {
            Write-Warning "⚠️  Certificate generation failed (non-critical): $_"
        }
    }
}

# ===============================================
# Step 5: Generate WiX Component Definitions
# ===============================================
Write-Host "`n🔥 Step 5: Generating WiX component definitions..." -ForegroundColor Green

# Check if heat.exe is available
$heatPath = (where.exe heat 2>$null) ?? ""
if (-not $heatPath) {
    Write-Warning "⚠️  WiX Toolset not found. Falling back to PowerShell-based installer..."
    Write-Host "   (Install WiX Toolset for MSI support: https://wixtoolset.org/)" -ForegroundColor Yellow
    Write-Host ""
    
    # Call the simple build script instead
    $simpleBuilder = Join-Path $root "Build-Installer-Simple.ps1"
    if (Test-Path $simpleBuilder) {
        Write-Host "🔄 Running Build-Installer-Simple.ps1..." -ForegroundColor Cyan
        & $simpleBuilder -NoVersionBump
        exit $LASTEXITCODE
    } else {
        Write-Error "❌ Build-Installer-Simple.ps1 not found"
        exit 1
    }
}

$heatOutput = Join-Path $installerDir "GeneratedComponents.wxs"
& heat.exe dir $publishDir `
    -cg RuntimeComponents `
    -gg -sfrag -srd -sreg `
    -dr INSTALLFOLDER `
    -var "var.PublishDir" `
    -out $heatOutput

if ($LASTEXITCODE -ne 0) {
    throw "heat.exe failed with exit code $LASTEXITCODE"
}

Write-Host "✅ Components generated: GeneratedComponents.wxs" -ForegroundColor Green

# ===============================================
# Step 6: Build WiX Project
# ===============================================
Write-Host "`n🔨 Step 6: Compiling and linking WiX installer..." -ForegroundColor Green

# Check if candle.exe and light.exe are available
$candlePath = (where.exe candle 2>$null) ?? ""
$lightPath = (where.exe light 2>$null) ?? ""
if (-not $candlePath -or -not $lightPath) {
    Write-Error "❌ WiX tools not found. Install WiX Toolset v4:"
    Write-Error "   https://wixtoolset.org/"
    exit 1
}

New-Item -ItemType Directory -Path $outputDir -Force | Out-Null
New-Item -ItemType Directory -Path (Join-Path $outputDir "obj") -Force | Out-Null

Push-Location $installerDir
try {
    # Compile
    Write-Host "  → Compiling WiX source files..." -ForegroundColor Gray
    & candle.exe `
        -dPublishDir=$publishDir `
        -dVersion=$buildVersion `
        -dBuildNumber=$buildNumber `
        -dSourceDir=$root `
        -arch x64 `
        -ext WixUtilExtension `
        -ext WixFirewallExtension `
        -ext WixUIExtension `
        -ext WixNetFxExtension `
        Product.wxs UI.wxs GeneratedComponents.wxs `
        -o (Join-Path $outputDir "obj\")
    
    if ($LASTEXITCODE -ne 0) {
        throw "candle.exe failed with exit code $LASTEXITCODE"
    }
    
    Write-Host "  ✓ Compilation successful" -ForegroundColor Gray
    
    # Link
    Write-Host "  → Linking MSI package..." -ForegroundColor Gray
    $msiOutput = Join-Path $outputDir "TWeightRS232Bridge-Setup-v$buildVersion.msi"
    
    & light.exe `
        -ext WixUtilExtension `
        -ext WixFirewallExtension `
        -ext WixUIExtension `
        -ext WixNetFxExtension `
        -spdb `
        -sice:ICE61 `
        -sice:ICE91 `
        -sice:ICE82 `
        (Join-Path $outputDir "obj\*.wixobj") `
        -o $msiOutput
    
    if ($LASTEXITCODE -ne 0) {
        throw "light.exe failed with exit code $LASTEXITCODE"
    }
    
    Write-Host "  ✓ Linking successful" -ForegroundColor Gray
    Write-Host "✅ MSI package created: TWeightRS232Bridge-Setup-v$buildVersion.msi" -ForegroundColor Green
    
    # Get file size
    $fileSize = (Get-Item $msiOutput).Length / 1MB
    Write-Host "   Size: $([math]::Round($fileSize, 2)) MB" -ForegroundColor Gray
    
    # ===============================================
    # Step 7: Sign MSI (if requested)
    # ===============================================
    if ($Sign) {
        Write-Host "`n🔏 Step 7: Signing MSI package..." -ForegroundColor Green
        
        if (-not $SignCertPath) {
            Write-Error "❌ -SignCertPath required when -Sign is specified"
            exit 1
        }
        
        if (-not (Test-Path $SignCertPath)) {
            Write-Error "❌ Certificate file not found: $SignCertPath"
            exit 1
        }
        
        $signtoolPath = (where.exe signtool 2>$null) ?? ""
        if (-not $signtoolPath) {
            Write-Error "❌ signtool.exe not found. Install Windows SDK."
            exit 1
        }
        
        $signArgs = @(
            "sign"
            "/f", $SignCertPath
            "/t", "http://timestamp.digicert.com"
            "/v"
        )
        
        if ($SignCertPassword) {
            $signArgs += "/p", $SignCertPassword
        }
        
        $signArgs += $msiOutput
        
        & signtool.exe @signArgs
        
        if ($LASTEXITCODE -ne 0) {
            Write-Error "❌ MSI signing failed"
            exit 1
        }
        
        Write-Host "✅ MSI signed successfully" -ForegroundColor Green
    }
    
}
finally {
    Pop-Location
}

# ===============================================
# Step 8: Generate Build Report
# ===============================================
Write-Host "`n" + ("=" * 70)
Write-Host "✨ Build Completed Successfully!" -ForegroundColor Green
Write-Host "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

$buildReport = @"
📊 BUILD REPORT
═════════════════════════════════════════════════════════════════

✅ Version Management
   • Version: $buildVersion
   • Build: #$buildNumber
   • Date: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')
   • Git: $(git rev-parse --short HEAD 2>$null)

📦 Output Files
   • MSI: $(Split-Path -Leaf $msiOutput)
   • Size: $([math]::Round($fileSize, 2)) MB
   • Path: $outputDir

🔧 Configuration
   • Framework: .NET 8.0 (Self-contained)
   • Platform: Windows x64
   • Architecture: 64-bit

📋 Included Components
   ✓ Application executable
   ✓ .NET Runtime (no external dependency)
   ✓ SSL Certificate setup script
   ✓ Service installer scripts
   ✓ Firewall configuration
   ✓ Start Menu shortcuts
   ✓ Web UI & documentation

🚀 To Install:
   msiexec /i "$msiOutput" /l*v install.log

📝 To Test:
   1. Run MSI installer
   2. Verify service: Get-Service TWeightRS232Bridge
   3. Access Web UI: http://localhost:5080

🔄 To Update Version:
   • Patch: .\build-installer.ps1 -Patch
   • Minor: .\build-installer.ps1 -Minor
   • Major: .\build-installer.ps1 -Major

═════════════════════════════════════════════════════════════════
"@

Write-Host $buildReport -ForegroundColor Cyan

# Save report to file
$reportFile = Join-Path $outputDir "BUILD_REPORT.txt"
$buildReport | Out-File $reportFile
Write-Host "`n📄 Report saved: BUILD_REPORT.txt" -ForegroundColor Gray

exit 0
