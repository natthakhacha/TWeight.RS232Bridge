#!/usr/bin/env pwsh
<#
.SYNOPSIS
    Install TWeight RS232 Bridge Windows Service
    
.DESCRIPTION
    This script installs the TWeight RS232 Bridge as a Windows Service.
    It handles service registration, firewall rules, SSL certificates, and URL ACLs.
    
.PARAMETER InstallPath
    Installation directory (default: C:\Program Files\TWeight\RS232Bridge)
    
.PARAMETER ServiceUser
    Service account (default: LocalSystem)
    
.PARAMETER HttpPort
    HTTP port (default: 5080)
    
.PARAMETER HttpsPort
    HTTPS port (default: 5443)
    
.PARAMETER Uninstall
    Uninstall the service instead of installing
    
.EXAMPLE
    .\Install-Service.ps1
    
.EXAMPLE
    .\Install-Service.ps1 -InstallPath "D:\Services\RS232Bridge"
    
.EXAMPLE
    .\Install-Service.ps1 -Uninstall
#>

param(
    [string]$InstallPath = "C:\Program Files\TWeight\RS232Bridge",
    [string]$ServiceUser = "LocalSystem",
    [int]$HttpPort = 5080,
    [int]$HttpsPort = 5443,
    [switch]$Uninstall,
    [switch]$Help
)

# Check for Administrator privileges
$isAdmin = ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Write-Host "❌ ERROR: This script requires Administrator privileges!" -ForegroundColor Red
    Write-Host "Please run PowerShell as Administrator and try again." -ForegroundColor Yellow
    exit 1
}

$ServiceName = "TWeightRS232Bridge"
$ServiceDisplayName = "TWeight RS232 Bridge"
$ServiceDescription = "RS232 to WebSocket Bridge for TWeight weighing systems. Provides serial port access via WebSocket and REST API."
$ExePath = Join-Path $InstallPath "TWeight.RS232Bridge.Service.exe"

function Write-Banner {
    Write-Host ""
    Write-Host "╔════════════════════════════════════════════════════════════════╗" -ForegroundColor Cyan
    Write-Host "║                                                                ║" -ForegroundColor Cyan
    Write-Host "║           TWeight RS232 Bridge - Service Installer            ║" -ForegroundColor Cyan
    Write-Host "║                                                                ║" -ForegroundColor Cyan
    Write-Host "╚════════════════════════════════════════════════════════════════╝" -ForegroundColor Cyan
    Write-Host ""
}

function Stop-ExistingService {
    $service = Get-Service -Name $ServiceName -ErrorAction SilentlyContinue
    if ($service) {
        if ($service.Status -eq 'Running') {
            Write-Host "⏹️  Stopping existing service..." -ForegroundColor Yellow
            Stop-Service -Name $ServiceName -Force
            Start-Sleep -Seconds 2
        }
    }
}

function Remove-ExistingService {
    $service = Get-Service -Name $ServiceName -ErrorAction SilentlyContinue
    if ($service) {
        Write-Host "🗑️  Removing existing service..." -ForegroundColor Yellow
        sc.exe delete $ServiceName | Out-Null
        Start-Sleep -Seconds 2
    }
}

function Install-ServiceFiles {
    Write-Host "📁 Installing files to: $InstallPath" -ForegroundColor Green
    
    # Create directories
    $dirs = @(
        $InstallPath,
        (Join-Path $InstallPath "logs"),
        (Join-Path $InstallPath "certs"),
        (Join-Path $InstallPath "wwwroot")
    )
    
    foreach ($dir in $dirs) {
        if (-not (Test-Path $dir)) {
            New-Item -ItemType Directory -Path $dir -Force | Out-Null
            Write-Host "  ✓ Created: $dir" -ForegroundColor DarkGray
        }
    }
    
    # Copy files from publish directory
    $sourceDir = Join-Path $PSScriptRoot "publish"
    if (-not (Test-Path $sourceDir)) {
        $sourceDir = $PSScriptRoot
    }
    
    Write-Host "  📦 Copying application files..." -ForegroundColor DarkGray
    
    # Copy all files
    Get-ChildItem -Path $sourceDir -Recurse | ForEach-Object {
        $relativePath = $_.FullName.Substring($sourceDir.Length + 1)
        $destPath = Join-Path $InstallPath $relativePath
        
        if ($_.PSIsContainer) {
            if (-not (Test-Path $destPath)) {
                New-Item -ItemType Directory -Path $destPath -Force | Out-Null
            }
        } else {
            $destDir = Split-Path $destPath -Parent
            if (-not (Test-Path $destDir)) {
                New-Item -ItemType Directory -Path $destDir -Force | Out-Null
            }
            Copy-Item -Path $_.FullName -Destination $destPath -Force
        }
    }
    
    Write-Host "  ✓ Files copied successfully" -ForegroundColor Green
}

function Configure-UrlAcl {
    Write-Host "🔗 Configuring URL ACL reservations..." -ForegroundColor Green
    
    # Remove old reservations if they exist
    netsh http delete urlacl url="http://+:$HttpPort/" 2>$null | Out-Null
    netsh http delete urlacl url="https://+:$HttpsPort/" 2>$null | Out-Null
    
    # Add new reservations
    netsh http add urlacl url="http://+:$HttpPort/" user="NT AUTHORITY\NETWORK SERVICE" | Out-Null
    netsh http add urlacl url="https://+:$HttpsPort/" user="NT AUTHORITY\NETWORK SERVICE" | Out-Null
    
    Write-Host "  ✓ URL ACL configured for ports $HttpPort and $HttpsPort" -ForegroundColor Green
}

function Configure-Firewall {
    Write-Host "🔥 Configuring Windows Firewall..." -ForegroundColor Green
    
    # Remove old rules
    Remove-NetFirewallRule -DisplayName "TWeight RS232 Bridge HTTP" -ErrorAction SilentlyContinue
    Remove-NetFirewallRule -DisplayName "TWeight RS232 Bridge HTTPS" -ErrorAction SilentlyContinue
    
    # Add HTTP rule
    New-NetFirewallRule -DisplayName "TWeight RS232 Bridge HTTP" `
        -Direction Inbound `
        -Protocol TCP `
        -LocalPort $HttpPort `
        -Action Allow `
        -Profile Any `
        -Description "Allow inbound HTTP traffic for TWeight RS232 Bridge" | Out-Null
    
    # Add HTTPS rule
    New-NetFirewallRule -DisplayName "TWeight RS232 Bridge HTTPS" `
        -Direction Inbound `
        -Protocol TCP `
        -LocalPort $HttpsPort `
        -Action Allow `
        -Profile Any `
        -Description "Allow inbound HTTPS/WebSocket traffic for TWeight RS232 Bridge" | Out-Null
    
    Write-Host "  ✓ Firewall rules added for ports $HttpPort and $HttpsPort" -ForegroundColor Green
}

function Generate-SslCertificate {
    Write-Host "🔐 Generating SSL certificate..." -ForegroundColor Green
    
    $certPath = Join-Path $InstallPath "certs"
    $pfxPath = Join-Path $certPath "server.pfx"
    $certName = "TWeight RS232 Bridge"
    
    # Check if certificate already exists
    if (Test-Path $pfxPath) {
        Write-Host "  ℹ️  SSL certificate already exists" -ForegroundColor Yellow
        return
    }
    
    try {
        # Create self-signed certificate
        $cert = New-SelfSignedCertificate `
            -Subject "CN=$certName" `
            -DnsName "localhost", $env:COMPUTERNAME, "127.0.0.1" `
            -CertStoreLocation "Cert:\LocalMachine\My" `
            -KeyExportPolicy Exportable `
            -KeySpec KeyExchange `
            -KeyLength 2048 `
            -HashAlgorithm SHA256 `
            -NotAfter (Get-Date).AddYears(10) `
            -FriendlyName $certName
        
        # Export to PFX
        $password = ConvertTo-SecureString -String "TWeight2026" -Force -AsPlainText
        Export-PfxCertificate -Cert $cert -FilePath $pfxPath -Password $password | Out-Null
        
        # Bind certificate to port
        $thumbprint = $cert.Thumbprint
        netsh http delete sslcert ipport="0.0.0.0:$HttpsPort" 2>$null | Out-Null
        netsh http add sslcert ipport="0.0.0.0:$HttpsPort" certhash=$thumbprint appid="{$(New-Guid)}" | Out-Null
        
        Write-Host "  ✓ SSL certificate generated and bound to port $HttpsPort" -ForegroundColor Green
    }
    catch {
        Write-Host "  ⚠️  Could not generate SSL certificate: $_" -ForegroundColor Yellow
        Write-Host "     HTTPS may not work properly." -ForegroundColor Yellow
    }
}

function Register-WindowsService {
    Write-Host "🔧 Registering Windows Service..." -ForegroundColor Green
    
    # Check if executable exists
    if (-not (Test-Path $ExePath)) {
        Write-Host "  ❌ ERROR: Executable not found: $ExePath" -ForegroundColor Red
        exit 1
    }
    
    # Create the service
    $binPath = "`"$ExePath`""
    
    sc.exe create $ServiceName `
        binPath= $binPath `
        DisplayName= "$ServiceDisplayName" `
        start= auto `
        obj= $ServiceUser | Out-Null
    
    # Set description
    sc.exe description $ServiceName "$ServiceDescription" | Out-Null
    
    # Set failure actions (restart on failure)
    sc.exe failure $ServiceName reset= 86400 actions= restart/5000/restart/10000/restart/30000 | Out-Null
    
    Write-Host "  ✓ Service registered: $ServiceName" -ForegroundColor Green
}

function Start-InstalledService {
    Write-Host "▶️  Starting service..." -ForegroundColor Green
    
    try {
        Start-Service -Name $ServiceName
        Start-Sleep -Seconds 3
        
        $service = Get-Service -Name $ServiceName
        if ($service.Status -eq 'Running') {
            Write-Host "  ✓ Service started successfully!" -ForegroundColor Green
        } else {
            Write-Host "  ⚠️  Service status: $($service.Status)" -ForegroundColor Yellow
        }
    }
    catch {
        Write-Host "  ⚠️  Could not start service: $_" -ForegroundColor Yellow
    }
}

function Show-InstallationSummary {
    Write-Host ""
    Write-Host "╔════════════════════════════════════════════════════════════════╗" -ForegroundColor Green
    Write-Host "║                 Installation Complete! ✅                      ║" -ForegroundColor Green
    Write-Host "╚════════════════════════════════════════════════════════════════╝" -ForegroundColor Green
    Write-Host ""
    Write-Host "📋 Installation Summary:" -ForegroundColor Cyan
    Write-Host "   Service Name: $ServiceName"
    Write-Host "   Install Path: $InstallPath"
    Write-Host "   HTTP Port:    $HttpPort"
    Write-Host "   HTTPS Port:   $HttpsPort"
    Write-Host ""
    Write-Host "🌐 Access Points:" -ForegroundColor Cyan
    Write-Host "   HTTP:      http://localhost:$HttpPort"
    Write-Host "   HTTPS:     https://localhost:$HttpsPort"
    Write-Host "   WebSocket: ws://localhost:$HttpPort/ws"
    Write-Host "   Swagger:   http://localhost:$HttpPort/swagger"
    Write-Host ""
    Write-Host "📂 Important Paths:" -ForegroundColor Cyan
    Write-Host "   Logs:     $InstallPath\logs"
    Write-Host "   Certs:    $InstallPath\certs"
    Write-Host "   Config:   $InstallPath\appsettings.json"
    Write-Host ""
    Write-Host "🔧 Service Commands:" -ForegroundColor Cyan
    Write-Host "   Status:   Get-Service $ServiceName"
    Write-Host "   Start:    Start-Service $ServiceName"
    Write-Host "   Stop:     Stop-Service $ServiceName"
    Write-Host "   Restart:  Restart-Service $ServiceName"
    Write-Host ""
}

function Uninstall-Service {
    Write-Banner
    Write-Host "🗑️  Uninstalling TWeight RS232 Bridge..." -ForegroundColor Yellow
    Write-Host ""
    
    # Stop and remove service
    Stop-ExistingService
    Remove-ExistingService
    
    # Remove firewall rules
    Write-Host "🔥 Removing firewall rules..." -ForegroundColor Yellow
    Remove-NetFirewallRule -DisplayName "TWeight RS232 Bridge HTTP" -ErrorAction SilentlyContinue
    Remove-NetFirewallRule -DisplayName "TWeight RS232 Bridge HTTPS" -ErrorAction SilentlyContinue
    Write-Host "  ✓ Firewall rules removed" -ForegroundColor Green
    
    # Remove URL ACL
    Write-Host "🔗 Removing URL ACL reservations..." -ForegroundColor Yellow
    netsh http delete urlacl url="http://+:$HttpPort/" 2>$null | Out-Null
    netsh http delete urlacl url="https://+:$HttpsPort/" 2>$null | Out-Null
    Write-Host "  ✓ URL ACL reservations removed" -ForegroundColor Green
    
    # Remove SSL binding
    Write-Host "🔐 Removing SSL certificate binding..." -ForegroundColor Yellow
    netsh http delete sslcert ipport="0.0.0.0:$HttpsPort" 2>$null | Out-Null
    Write-Host "  ✓ SSL binding removed" -ForegroundColor Green
    
    # Ask about files
    $removeFiles = Read-Host "Remove installation files? (y/N)"
    if ($removeFiles -eq 'y' -or $removeFiles -eq 'Y') {
        if (Test-Path $InstallPath) {
            Remove-Item -Path $InstallPath -Recurse -Force
            Write-Host "  ✓ Installation files removed" -ForegroundColor Green
        }
    } else {
        Write-Host "  ℹ️  Files kept at: $InstallPath" -ForegroundColor Yellow
    }
    
    Write-Host ""
    Write-Host "✅ Uninstallation complete!" -ForegroundColor Green
    Write-Host ""
}

# Main execution
if ($Help) {
    Get-Help $MyInvocation.MyCommand.Path -Detailed
    exit 0
}

if ($Uninstall) {
    Uninstall-Service
    exit 0
}

# Installation
Write-Banner

Write-Host "📋 Installation Configuration:" -ForegroundColor Cyan
Write-Host "   Path:       $InstallPath"
Write-Host "   Service:    $ServiceName"
Write-Host "   HTTP Port:  $HttpPort"
Write-Host "   HTTPS Port: $HttpsPort"
Write-Host ""

# Confirm installation
$confirm = Read-Host "Continue with installation? (Y/n)"
if ($confirm -eq 'n' -or $confirm -eq 'N') {
    Write-Host "Installation cancelled." -ForegroundColor Yellow
    exit 0
}

Write-Host ""

# Run installation steps
Stop-ExistingService
Remove-ExistingService
Install-ServiceFiles
Configure-UrlAcl
Configure-Firewall
Generate-SslCertificate
Register-WindowsService
Start-InstalledService
Show-InstallationSummary
