#!/usr/bin/env pwsh
# Initialize TWeight RS232 Bridge installer environment

param(
    [switch]$Install = $false,
    [switch]$Clean = $false
)

$ErrorActionPreference = "Stop"
$root = (Split-Path -Parent $MyInvocation.MyCommand.Path)

Write-Host "🔧 Initializing TWeight RS232 Bridge Installer Environment" -ForegroundColor Cyan
Write-Host "=" * 70

# ===============================================
# Check Prerequisites
# ===============================================
Write-Host "`n📋 Checking prerequisites..." -ForegroundColor Green

$prerequisites = @(
    @{ Name = "PowerShell 7+"; Check = { $PSVersionTable.PSVersion.Major -ge 7 }; Install = "https://github.com/PowerShell/PowerShell" }
    @{ Name = ".NET 8.0 SDK"; Check = { dotnet --list-sdks | Select-String "8\." }; Install = "https://dotnet.microsoft.com/download" }
    @{ Name = "WiX Toolset v4"; Check = { where.exe heat 2>$null }; Install = "https://wixtoolset.org/" }
    @{ Name = "Git"; Check = { where.exe git 2>$null }; Install = "https://git-scm.com/" }
)

$allOk = $true
foreach ($prereq in $prerequisites) {
    try {
        $result = & $prereq.Check
        if ($result) {
            Write-Host "  ✅ $($prereq.Name)" -ForegroundColor Green
        }
        else {
            Write-Host "  ❌ $($prereq.Name) - Not found" -ForegroundColor Red
            Write-Host "     Install from: $($prereq.Install)" -ForegroundColor Yellow
            $allOk = $false
        }
    }
    catch {
        Write-Host "  ❌ $($prereq.Name) - Error checking" -ForegroundColor Red
        Write-Host "     Install from: $($prereq.Install)" -ForegroundColor Yellow
        $allOk = $false
    }
}

if (-not $allOk) {
    Write-Host "`n⚠️  Some prerequisites are missing. Please install them before continuing." -ForegroundColor Yellow
    Write-Host "   You can still continue, but the build may fail." -ForegroundColor Gray
}

# ===============================================
# Create Directory Structure
# ===============================================
Write-Host "`n📁 Creating directory structure..." -ForegroundColor Green

$dirs = @(
    "scripts"
    "installer"
    "certs"
    "output"
    "publish"
    "src/TWeight.RS232Bridge.Service/wwwroot"
    "src/TWeight.RS232Bridge.Core"
    "public"
)

foreach ($dir in $dirs) {
    $fullPath = Join-Path $root $dir
    if (-not (Test-Path $fullPath)) {
        New-Item -ItemType Directory -Path $fullPath -Force | Out-Null
        Write-Host "  ✓ Created: $dir" -ForegroundColor Gray
    }
    else {
        Write-Host "  ✓ Exists: $dir" -ForegroundColor Gray
    }
}

# ===============================================
# Clean Artifacts (if requested)
# ===============================================
if ($Clean) {
    Write-Host "`n🧹 Cleaning build artifacts..." -ForegroundColor Yellow
    
    $cleanDirs = @(
        "publish"
        "output"
        "src/TWeight.RS232Bridge.Service/bin"
        "src/TWeight.RS232Bridge.Service/obj"
        "src/TWeight.RS232Bridge.Core/bin"
        "src/TWeight.RS232Bridge.Core/obj"
    )
    
    foreach ($dir in $cleanDirs) {
        $fullPath = Join-Path $root $dir
        if (Test-Path $fullPath) {
            Remove-Item $fullPath -Recurse -Force
            Write-Host "  ✓ Removed: $dir" -ForegroundColor Gray
        }
    }
}

# ===============================================
# Initialize Git (if needed)
# ===============================================
if (-not (Test-Path (Join-Path $root ".git"))) {
    Write-Host "`n📦 Initializing Git repository..." -ForegroundColor Yellow
    Push-Location $root
    try {
        git init
        Write-Host "  ✓ Git initialized" -ForegroundColor Green
    }
    finally {
        Pop-Location
    }
}

# ===============================================
# Restore NuGet Packages
# ===============================================
if ($Install) {
    Write-Host "`n📥 Restoring NuGet packages..." -ForegroundColor Green
    
    Push-Location (Join-Path $root "src")
    try {
        dotnet restore
        Write-Host "  ✓ Packages restored" -ForegroundColor Green
    }
    catch {
        Write-Host "  ❌ Failed to restore packages: $_" -ForegroundColor Red
        exit 1
    }
    finally {
        Pop-Location
    }
}

# ===============================================
# Display Summary
# ===============================================
Write-Host "`n" + ("=" * 70)
Write-Host "✨ Initialization Complete!" -ForegroundColor Green
Write-Host "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

Write-Host "`n📖 Next Steps:" -ForegroundColor Cyan
Write-Host "  1. Review the plan: cat WINDOWS_SERVICE_MSI_PLAN.md"
Write-Host "  2. Update version: .\scripts\version.ps1 -Minor"
Write-Host "  3. Build installer: .\build-installer.ps1"
Write-Host "  4. Test on clean VM: msiexec /i output\TWeightRS232Bridge-Setup-v*.msi /l*v"

Write-Host "`n💡 Useful Commands:" -ForegroundColor Yellow
Write-Host "  • Build with patch bump: .\build-installer.ps1"
Write-Host "  • Build with minor bump: .\build-installer.ps1 -Minor"
Write-Host "  • Clean and rebuild: .\build-installer.ps1 -Clean"
Write-Host "  • Check service: Get-Service TWeightRS232Bridge"
Write-Host "  • View logs: Get-Content 'C:\Program Files\TWeight\RS232Bridge\logs\bridge-*.log' -Tail 50"

Write-Host "`n📚 Documentation:" -ForegroundColor Yellow
Write-Host "  • Plan: WINDOWS_SERVICE_MSI_PLAN.md"
Write-Host "  • Install Guide: installer/INSTALLATION_GUIDE.md"
Write-Host "  • Release Guide: installer/RELEASE_CHECKLIST.md"

Write-Host "`n" + ("=" * 70)
