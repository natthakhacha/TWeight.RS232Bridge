# PowerShell script to install/uninstall TWeight RS232 Bridge as Windows Service
# Run as Administrator

param(
    [Parameter(Mandatory=$false)]
    [ValidateSet("install", "uninstall", "start", "stop", "restart", "status")]
    [string]$Action = "status"
)

$ServiceName = "TWeight.RS232Bridge"
$DisplayName = "TWeight RS232 Bridge"
$Description = "RS232 to WebSocket Bridge for TWeight System"
$ExePath = Join-Path $PSScriptRoot "publish\TWeight.RS232Bridge.Service.exe"

function Test-Admin {
    $currentUser = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($currentUser)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Install-BridgeService {
    if (-not (Test-Admin)) {
        Write-Host "Error: Please run as Administrator" -ForegroundColor Red
        return
    }
    
    if (-not (Test-Path $ExePath)) {
        Write-Host "Error: Service executable not found at $ExePath" -ForegroundColor Red
        Write-Host "Please run 'dotnet publish' first" -ForegroundColor Yellow
        return
    }
    
    $service = Get-Service -Name $ServiceName -ErrorAction SilentlyContinue
    if ($service) {
        Write-Host "Service already exists. Stopping..." -ForegroundColor Yellow
        Stop-Service -Name $ServiceName -Force
        sc.exe delete $ServiceName
        Start-Sleep -Seconds 2
    }
    
    Write-Host "Installing service..." -ForegroundColor Cyan
    
    New-Service -Name $ServiceName `
        -BinaryPathName $ExePath `
        -DisplayName $DisplayName `
        -StartupType Automatic `
        -Description $Description
    
    # Set recovery options
    sc.exe failure $ServiceName reset= 86400 actions= restart/60000/restart/60000/restart/60000
    
    Write-Host "Service installed successfully!" -ForegroundColor Green
    
    # Register URL ACLs
    Write-Host "Registering URL ACLs..." -ForegroundColor Cyan
    netsh http add urlacl url=http://+:3002/api/ws/ user=Everyone 2>$null
    netsh http add urlacl url=http://+:5080/ user=Everyone 2>$null
    
    Write-Host "Starting service..." -ForegroundColor Cyan
    Start-Service -Name $ServiceName
    
    Write-Host "`nService is running!" -ForegroundColor Green
    Write-Host "Web UI: http://localhost:5080" -ForegroundColor Cyan
    Write-Host "WebSocket: ws://localhost:3002/api/ws" -ForegroundColor Cyan
}

function Uninstall-BridgeService {
    if (-not (Test-Admin)) {
        Write-Host "Error: Please run as Administrator" -ForegroundColor Red
        return
    }
    
    $service = Get-Service -Name $ServiceName -ErrorAction SilentlyContinue
    if (-not $service) {
        Write-Host "Service not found" -ForegroundColor Yellow
        return
    }
    
    Write-Host "Stopping service..." -ForegroundColor Cyan
    Stop-Service -Name $ServiceName -Force -ErrorAction SilentlyContinue
    Start-Sleep -Seconds 2
    
    Write-Host "Removing service..." -ForegroundColor Cyan
    sc.exe delete $ServiceName
    
    # Remove URL ACLs
    netsh http delete urlacl url=http://+:3002/api/ws/ 2>$null
    netsh http delete urlacl url=http://+:5080/ 2>$null
    
    Write-Host "Service uninstalled successfully!" -ForegroundColor Green
}

function Start-BridgeService {
    if (-not (Test-Admin)) {
        Write-Host "Error: Please run as Administrator" -ForegroundColor Red
        return
    }
    
    Start-Service -Name $ServiceName
    Write-Host "Service started" -ForegroundColor Green
}

function Stop-BridgeService {
    if (-not (Test-Admin)) {
        Write-Host "Error: Please run as Administrator" -ForegroundColor Red
        return
    }
    
    Stop-Service -Name $ServiceName -Force
    Write-Host "Service stopped" -ForegroundColor Green
}

function Restart-BridgeService {
    if (-not (Test-Admin)) {
        Write-Host "Error: Please run as Administrator" -ForegroundColor Red
        return
    }
    
    Restart-Service -Name $ServiceName
    Write-Host "Service restarted" -ForegroundColor Green
}

function Get-BridgeServiceStatus {
    $service = Get-Service -Name $ServiceName -ErrorAction SilentlyContinue
    
    if (-not $service) {
        Write-Host "Service not installed" -ForegroundColor Yellow
        return
    }
    
    Write-Host "`n=== TWeight RS232 Bridge Status ===" -ForegroundColor Cyan
    Write-Host "Name:   $($service.Name)"
    Write-Host "Status: $($service.Status)" -ForegroundColor $(if ($service.Status -eq 'Running') { 'Green' } else { 'Red' })
    Write-Host "Type:   $($service.StartType)"
    
    if ($service.Status -eq 'Running') {
        Write-Host "`nEndpoints:" -ForegroundColor Cyan
        Write-Host "  Web UI:    http://localhost:5080"
        Write-Host "  Swagger:   http://localhost:5080/swagger"
        Write-Host "  WebSocket: ws://localhost:3002/api/ws"
    }
}

# Main
switch ($Action) {
    "install"   { Install-BridgeService }
    "uninstall" { Uninstall-BridgeService }
    "start"     { Start-BridgeService }
    "stop"      { Stop-BridgeService }
    "restart"   { Restart-BridgeService }
    "status"    { Get-BridgeServiceStatus }
}
