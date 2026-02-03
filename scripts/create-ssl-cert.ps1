# สร้าง Self-Signed SSL Certificate สำหรับ TWeight RS232 Bridge
# รัน script นี้ด้วย PowerShell Admin

param(
    [string]$IPAddress = "",
    [string]$OutputPath = "../certs",
    [string]$Password = "TWeight2026!"
)

# หา IP address ของเครื่อง
if (-not $IPAddress) {
    $IPAddress = (Get-NetIPAddress -AddressFamily IPv4 | Where-Object { $_.InterfaceAlias -notlike "*Loopback*" -and $_.IPAddress -notlike "169.*" } | Select-Object -First 1).IPAddress
    Write-Host "Detected IP Address: $IPAddress" -ForegroundColor Cyan
}

# สร้าง folder
$certFolder = Join-Path $PSScriptRoot $OutputPath
if (-not (Test-Path $certFolder)) {
    New-Item -ItemType Directory -Path $certFolder -Force | Out-Null
}

$certPath = Join-Path $certFolder "rs232bridge.pfx"
$certName = "TWeight RS232 Bridge"

Write-Host ""
Write-Host "=== Creating Self-Signed SSL Certificate ===" -ForegroundColor Green
Write-Host "IP Address: $IPAddress" -ForegroundColor Yellow
Write-Host "Output: $certPath" -ForegroundColor Yellow
Write-Host ""

# สร้าง certificate
try {
    $cert = New-SelfSignedCertificate `
        -Subject "CN=$certName" `
        -DnsName "localhost", $IPAddress, "127.0.0.1", $env:COMPUTERNAME `
        -KeyAlgorithm RSA `
        -KeyLength 2048 `
        -NotBefore (Get-Date) `
        -NotAfter (Get-Date).AddYears(5) `
        -CertStoreLocation "Cert:\CurrentUser\My" `
        -FriendlyName $certName `
        -HashAlgorithm SHA256 `
        -KeyUsage DigitalSignature, KeyEncipherment `
        -TextExtension @("2.5.29.37={text}1.3.6.1.5.5.7.3.1")
    
    Write-Host "Certificate created successfully!" -ForegroundColor Green
    Write-Host "Thumbprint: $($cert.Thumbprint)" -ForegroundColor Cyan
    
    # Export เป็น PFX
    $securePassword = ConvertTo-SecureString -String $Password -Force -AsPlainText
    Export-PfxCertificate -Cert $cert -FilePath $certPath -Password $securePassword | Out-Null
    
    Write-Host ""
    Write-Host "Certificate exported to: $certPath" -ForegroundColor Green
    Write-Host "Password: $Password" -ForegroundColor Yellow
    Write-Host ""
    
    # Trust certificate
    Write-Host "Adding certificate to Trusted Root..." -ForegroundColor Cyan
    $store = New-Object System.Security.Cryptography.X509Certificates.X509Store("Root", "CurrentUser")
    $store.Open("ReadWrite")
    $store.Add($cert)
    $store.Close()
    
    Write-Host "Certificate trusted successfully!" -ForegroundColor Green
    Write-Host ""
    Write-Host "=== Configuration for appsettings.json ===" -ForegroundColor Magenta
    Write-Host @"
{
  "Bridge": {
    "WebApi": {
      "EnableSsl": true,
      "CertificatePath": "$($certPath -replace '\\', '\\\\')",
      "CertificatePassword": "$Password"
    }
  }
}
"@
    
} catch {
    Write-Host "Error creating certificate: $_" -ForegroundColor Red
    exit 1
}

Write-Host ""
Write-Host "Done! Restart the RS232 Bridge service to use the new certificate." -ForegroundColor Green
