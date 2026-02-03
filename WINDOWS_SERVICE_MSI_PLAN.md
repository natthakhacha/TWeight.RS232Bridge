# แผนงานพัฒนา TWeight.RS232Bridge เป็น Windows Service พร้อม MSI Installer

## 📋 ภาพรวมโครงการ

แผนงานนี้จะครอบคลุมการพัฒนา TWeight.RS232Bridge ให้พร้อมใช้งานในเชิงพาณิชย์ โดยมีการติดตั้งแบบมืออาชีพผ่าน MSI Installer เดียว ที่รวม:
- Windows Service ที่ทำงานอัตโนมัติเมื่อเปิดเครื่อง
- .NET 8.0 Runtime (Self-contained deployment)
- Web UI สำหรับการจัดการ
- SSL Certificate สำหรับการเชื่อมต่อที่ปลอดภัย
- Configuration tools และ documentation

## 🎯 วัตถุประสงค์

1. ✅ สร้าง Windows Service ที่เสถียรและทำงานอัตโนมัติ
2. ✅ สร้าง MSI Installer แบบ Single-file ที่ติดตั้งง่าย
3. ✅ รวม .NET Runtime ไม่ต้องติดตั้งแยก (Self-contained)
4. ✅ มี GUI สำหรับการตั้งค่าระหว่างติดตั้ง
5. ✅ สร้างและติดตั้ง SSL Certificate อัตโนมัติ
6. ✅ ตั้งค่า Firewall และ URL ACL อัตโนมัติ
7. ✅ มีระบบ Uninstaller ที่ทำความสะอาดครบถ้วน

---

## � ระบบควบคุมเวอร์ชัน (Version Control System)

### Semantic Versioning Strategy

```
VERSION FORMAT: MAJOR.MINOR.PATCH
Example: 1.0.0
├── MAJOR: Breaking changes (ต้อง reinstall)
├── MINOR: New features (ต้องอัพเดท)
└── PATCH: Bug fixes (ต้องอัพเดท)

VERSION FILE: version.json
{
  "version": "1.0.0",
  "build": 1,
  "releaseDate": "2026-01-31",
  "previousVersions": [
    { "version": "1.0.0-rc1", "date": "2026-01-25" }
  ],
  "changeLog": {
    "1.0.0": "Initial release",
    "1.0.1": "Bug fixes"
  }
}
```

### Auto-Version Bumping (ทุกครั้ง Build)

```powershell
# build-installer.ps1 ให้รองรับ:
# 1. Auto-detect current version
# 2. Increment PATCH เมื่อ build อีกครั้ง (ถ้า code ไม่เปลี่ยน)
# 3. Increment MINOR/MAJOR ได้ด้วย manual flag
# 4. Update ทั้ง .csproj, WiX, version.json, release notes

./build-installer.ps1                    # Auto PATCH increment
./build-installer.ps1 -Minor             # MINOR increment  
./build-installer.ps1 -Major             # MAJOR increment
./build-installer.ps1 -Version "1.1.0"   # Manual version
./build-installer.ps1 -NoVersionBump     # Keep current version
./build-installer.ps1 -Message "Fix serial port bug"  # Add changelog
```

### Build Number Management

Build number increments ทุกครั้งที่ build แม้จะไม่เปลี่ยน version เพื่อ track rebuild iterations:
- Version 1.0.0 Build #1 → Version 1.0.0 Build #2 (ไม่เปลี่ยน semantic version)
- Version 1.0.0 Build #10 → Version 1.0.1 Build #11 (increment PATCH and build)

### Upgrade vs New Install Logic

| Scenario | Current → New | Action | MSI Behavior |
|----------|---------------|--------|--------------|
| 1.0.0 → 1.0.1 | PATCH | Auto-update | MajorUpgrade: minor |
| 1.0.0 → 1.1.0 | MINOR | Auto-update | MajorUpgrade: minor |
| 1.0.0 → 2.0.0 | MAJOR | Force reinstall | MajorUpgrade: full |
| 1.0.1 → 1.0.0 | Downgrade | Block ❌ | Error message |

### WiX Upgrade Configuration

```xml
<!-- Update logic in Product.wxs -->
<MajorUpgrade 
  DowngradeErrorMessage="A newer version is already installed."
  AllowDowngrades="no"
  AllowSameVersionUpgrades="yes"
  Schedule="afterInstallExecute" />

<!-- Service auto-restart after upgrade -->
<Custom Action="StopService" Before="InstallFiles">
  NOT REMOVE AND UPGRADINGPRODUCTCODE
</Custom>
<Custom Action="StartService" After="GenerateCertificate">
  NOT REMOVE AND UPGRADINGPRODUCTCODE
</Custom>
```

### Release File Naming

```
TWeightRS232Bridge-Setup-v1.0.0.msi      # GA Release
TWeightRS232Bridge-Setup-v1.0.0-rc1.msi  # Release Candidate
TWeightRS232Bridge-Setup-v1.0.0-beta.msi # Beta
```

### Update Documentation

**ไฟล์ที่อัพเดทอัตโนมัติ**:
- `.csproj` → `<Version>`, `<AssemblyVersion>`, `<FileVersion>`
- `version.json` → build number, release date
- `CHANGELOG.md` → auto-append entry
- `WiX Product.wxs` → Product Version
- Release notes → generated from git commits

---

## �📅 แผนการดำเนินงาน (Timeline: 5-7 วัน)

### Phase 1: เตรียม Service Infrastructure (Day 1-2)

#### 1.1 ปรับปรุง Windows Service Configuration

**ไฟล์**: `TWeight.RS232Bridge.Service.csproj`

```xml
<PropertyGroup>
  <OutputType>Exe</OutputType>
  <TargetFramework>net8.0-windows</TargetFramework>
  <RuntimeIdentifier>win-x64</RuntimeIdentifier>
  <SelfContained>true</SelfContained>
  <PublishSingleFile>false</PublishSingleFile> <!-- MSI จะรวมให้เอง -->
  <PublishTrimmed>false</PublishTrimmed> <!-- ป้องกัน reflection issues -->
  <EnableCompressionInSingleFile>true</EnableCompressionInSingleFile>
  <IncludeNativeLibrariesForSelfExtract>true</IncludeNativeLibrariesForSelfExtract>
  
  <!-- Version Info -->
  <Version>1.0.0</Version>
  <AssemblyVersion>1.0.0.0</AssemblyVersion>
  <FileVersion>1.0.0.0</FileVersion>
  <Company>TWeight</Company>
  <Product>TWeight RS232 Bridge</Product>
  <Copyright>Copyright © 2026 TWeight</Copyright>
  
  <!-- Windows Service -->
  <UseWindowsForms>false</UseWindowsForms>
  <ApplicationIcon>icon.ico</ApplicationIcon>
</PropertyGroup>

<ItemGroup>
  <!-- เพิ่ม Windows Service Support -->
  <PackageReference Include="Microsoft.Extensions.Hosting.WindowsServices" Version="8.0.1" />
  
  <!-- Service Installer -->
  <PackageReference Include="Microsoft.Extensions.Hosting" Version="8.0.1" />
</ItemGroup>
```

#### 1.2 เพิ่ม Service Lifecycle Management

**สร้างไฟล์ใหม่**: `src/TWeight.RS232Bridge.Service/ServiceLifetime.cs`

```csharp
using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Logging;

namespace TWeight.RS232Bridge.Service;

public class ServiceLifetime : IHostLifetime
{
    private readonly ILogger<ServiceLifetime> _logger;
    private readonly ApplicationLifetime _applicationLifetime;

    public ServiceLifetime(
        ILogger<ServiceLifetime> logger,
        IHostApplicationLifetime applicationLifetime)
    {
        _logger = logger;
        _applicationLifetime = applicationLifetime as ApplicationLifetime 
            ?? throw new ArgumentNullException(nameof(applicationLifetime));
    }

    public Task WaitForStartAsync(CancellationToken cancellationToken)
    {
        _logger.LogInformation("Service is starting...");
        return Task.CompletedTask;
    }

    public Task StopAsync(CancellationToken cancellationToken)
    {
        _logger.LogInformation("Service is stopping...");
        return Task.CompletedTask;
    }
}
```

#### 1.3 อัพเดท Program.cs สำหรับ Service Mode

**แก้ไข**: `src/TWeight.RS232Bridge.Service/Program.cs`

```csharp
using Serilog;
using TWeight.RS232Bridge.Service;

// ตั้งค่า Logging สำหรับ Service
var logPath = Path.Combine(
    Environment.GetFolderPath(Environment.SpecialFolder.CommonApplicationData),
    "TWeight", "RS232Bridge", "logs");

Directory.CreateDirectory(logPath);

Log.Logger = new LoggerConfiguration()
    .MinimumLevel.Information()
    .MinimumLevel.Override("Microsoft", LogEventLevel.Warning)
    .WriteTo.Console()
    .WriteTo.File(
        Path.Combine(logPath, "bridge-.log"),
        rollingInterval: RollingInterval.Day,
        retainedFileCountLimit: 30,
        outputTemplate: "[{Timestamp:yyyy-MM-dd HH:mm:ss.fff zzz}] [{Level:u3}] {Message:lj}{NewLine}{Exception}")
    .CreateLogger();

try
{
    var builder = WebApplication.CreateBuilder(args);
    
    // ใช้ Serilog
    builder.Host.UseSerilog();
    
    // เพิ่ม Windows Service support
    builder.Services.AddWindowsService(options =>
    {
        options.ServiceName = "TWeightRS232Bridge";
    });
    
    // ตั้งค่า URLs สำหรับ production
    if (args.Contains("--service"))
    {
        builder.WebHost.UseUrls("http://localhost:5080", "https://localhost:5443");
    }
    
    // ... เหมือนเดิม
    
    var app = builder.Build();
    
    Log.Information("TWeight RS232 Bridge is ready");
    await app.RunAsync();
}
catch (Exception ex)
{
    Log.Fatal(ex, "Service terminated unexpectedly");
    throw;
}
finally
{
    Log.CloseAndFlush();
}
```

---

### Phase 2: สร้าง WiX Installer Project (Day 2-3)

#### 2.1 ติดตั้ง WiX Toolset

```powershell
# ติดตั้ง WiX Toolset v4
dotnet new install WiX.Templates

# หรือดาวน์โหลดจาก
# https://wixtoolset.org/
```

#### 2.2 สร้าง WiX Project

**สร้าง**: `TWeight.RS232Bridge/installer/TWeight.RS232Bridge.Installer.wixproj`

```xml
<Project Sdk="WixToolset.Sdk/4.0.0">
  <PropertyGroup>
    <OutputName>TWeightRS232Bridge-Setup</OutputName>
    <OutputType>Package</OutputType>
    <WixTargetsPath>$(MSBuildExtensionsPath)\WiX Toolset\v4\wix.targets</WixTargetsPath>
    
    <!-- Product Information -->
    <ProductVersion>1.0.0</ProductVersion>
    <ProductName>TWeight RS232 Bridge</ProductName>
    <Manufacturer>TWeight</Manufacturer>
    <ProductCode>*</ProductCode> <!-- Auto-generate GUID -->
    <UpgradeCode>12345678-1234-1234-1234-123456789ABC</UpgradeCode>
  </PropertyGroup>

  <ItemGroup>
    <PackageReference Include="WixToolset.UI.wixext" Version="4.0.0" />
    <PackageReference Include="WixToolset.Util.wixext" Version="4.0.0" />
    <PackageReference Include="WixToolset.Firewall.wixext" Version="4.0.0" />
  </ItemGroup>

  <ItemGroup>
    <Compile Include="Product.wxs" />
    <Compile Include="UI.wxs" />
    <Compile Include="Features.wxs" />
  </ItemGroup>
</Project>
```

#### 2.3 Main Product Definition

**สร้าง**: `installer/Product.wxs`

```xml
<?xml version="1.0" encoding="UTF-8"?>
<Wix xmlns="http://wixtoolset.org/schemas/v4/wxs"
     xmlns:util="http://wixtoolset.org/schemas/v4/wxs/util"
     xmlns:fire="http://wixtoolset.org/schemas/v4/wxs/firewall">
  
  <Product Id="*" 
           Name="TWeight RS232 Bridge" 
           Language="1033" 
           Version="1.0.0" 
           Manufacturer="TWeight" 
           UpgradeCode="12345678-1234-1234-1234-123456789ABC">
    
    <Package InstallerVersion="500" 
             Compressed="yes" 
             InstallScope="perMachine"
             Description="RS232 to WebSocket Bridge for TWeight System"
             Comments="Visit https://github.com/natthakhacha/Tweightv3"
             Manufacturer="TWeight" />

    <!-- ป้องกันการติดตั้งซ้อน -->
    <MajorUpgrade 
      DowngradeErrorMessage="A newer version is already installed."
      Schedule="afterInstallExecute" />
    
    <!-- ตรวจสอบ Windows Version -->
    <Launch Condition="VersionNT &gt;= 603" 
            Message="This application requires Windows 8.1 or later." />
    
    <!-- Media -->
    <MediaTemplate EmbedCab="yes" CompressionLevel="high" />
    
    <!-- Properties -->
    <Property Id="WIXUI_INSTALLDIR" Value="INSTALLFOLDER" />
    <Property Id="INSTALLDIR_DEFAULT" Value="[ProgramFiles64Folder]TWeight\RS232Bridge" />
    
    <!-- Features -->
    <Feature Id="ProductFeature" 
             Title="TWeight RS232 Bridge" 
             Level="1"
             ConfigurableDirectory="INSTALLFOLDER"
             Description="Main application files">
      <ComponentGroupRef Id="ProductComponents" />
      <ComponentGroupRef Id="RuntimeComponents" />
      <ComponentRef Id="ServiceComponent" />
      <ComponentRef Id="FirewallComponent" />
      <ComponentRef Id="CertificateComponent" />
    </Feature>
    
    <!-- UI -->
    <UIRef Id="CustomUI" />
    
    <!-- Icons -->
    <Icon Id="icon.ico" SourceFile="$(var.SourceDir)\icon.ico"/>
    <Property Id="ARPPRODUCTICON" Value="icon.ico" />
    
    <!-- Service Installation -->
    <CustomAction Id="InstallService"
                  Directory="INSTALLFOLDER"
                  Execute="deferred"
                  Impersonate="no"
                  Return="check"
                  ExeCommand="sc.exe create &quot;TWeightRS232Bridge&quot; binPath= &quot;[INSTALLFOLDER]TWeight.RS232Bridge.Service.exe --service&quot; start= auto DisplayName= &quot;TWeight RS232 Bridge&quot; depend= Tcpip" />
    
    <CustomAction Id="StartService"
                  Directory="INSTALLFOLDER"
                  Execute="deferred"
                  Impersonate="no"
                  Return="ignore"
                  ExeCommand="sc.exe start &quot;TWeightRS232Bridge&quot;" />
    
    <CustomAction Id="StopService"
                  Directory="INSTALLFOLDER"
                  Execute="deferred"
                  Impersonate="no"
                  Return="ignore"
                  ExeCommand="sc.exe stop &quot;TWeightRS232Bridge&quot;" />
    
    <CustomAction Id="DeleteService"
                  Directory="INSTALLFOLDER"
                  Execute="deferred"
                  Impersonate="no"
                  Return="ignore"
                  ExeCommand="sc.exe delete &quot;TWeightRS232Bridge&quot;" />
    
    <!-- URL ACL Configuration -->
    <CustomAction Id="ConfigureUrlAcl"
                  Directory="INSTALLFOLDER"
                  Execute="deferred"
                  Impersonate="no"
                  Return="check"
                  ExeCommand="netsh.exe http add urlacl url=http://+:5080/ user=Everyone" />
    
    <CustomAction Id="RemoveUrlAcl"
                  Directory="INSTALLFOLDER"
                  Execute="deferred"
                  Impersonate="no"
                  Return="ignore"
                  ExeCommand="netsh.exe http delete urlacl url=http://+:5080/" />
    
    <!-- SSL Certificate Setup -->
    <CustomAction Id="GenerateCertificate"
                  Directory="INSTALLFOLDER"
                  Execute="deferred"
                  Impersonate="no"
                  Return="check"
                  ExeCommand="powershell.exe -ExecutionPolicy Bypass -File &quot;[INSTALLFOLDER]scripts\install-cert.ps1&quot;" />
    
    <!-- Installation Sequence -->
    <InstallExecuteSequence>
      <Custom Action="StopService" Before="InstallFiles">(REMOVE="ALL")</Custom>
      <Custom Action="InstallService" After="InstallFiles">NOT REMOVE</Custom>
      <Custom Action="ConfigureUrlAcl" After="InstallService">NOT REMOVE</Custom>
      <Custom Action="GenerateCertificate" After="ConfigureUrlAcl">NOT REMOVE</Custom>
      <Custom Action="StartService" After="GenerateCertificate">NOT REMOVE</Custom>
      <Custom Action="DeleteService" After="StopService">(REMOVE="ALL")</Custom>
      <Custom Action="RemoveUrlAcl" After="DeleteService">(REMOVE="ALL")</Custom>
    </InstallExecuteSequence>
    
  </Product>
  
  <!-- Directory Structure -->
  <Fragment>
    <Directory Id="TARGETDIR" Name="SourceDir">
      <Directory Id="ProgramFiles64Folder">
        <Directory Id="CompanyFolder" Name="TWeight">
          <Directory Id="INSTALLFOLDER" Name="RS232Bridge">
            <Directory Id="LogsFolder" Name="logs" />
            <Directory Id="CertsFolder" Name="certs" />
            <Directory Id="ScriptsFolder" Name="scripts" />
            <Directory Id="WwwrootFolder" Name="wwwroot" />
          </Directory>
        </Directory>
      </Directory>
      
      <!-- ProgramData for config -->
      <Directory Id="CommonAppDataFolder">
        <Directory Id="CompanyDataFolder" Name="TWeight">
          <Directory Id="AppDataFolder" Name="RS232Bridge">
            <Directory Id="ConfigFolder" Name="config" />
          </Directory>
        </Directory>
      </Directory>
      
      <!-- Start Menu -->
      <Directory Id="ProgramMenuFolder">
        <Directory Id="ApplicationProgramsFolder" Name="TWeight RS232 Bridge"/>
      </Directory>
    </Directory>
  </Fragment>
  
  <!-- Components -->
  <Fragment>
    <!-- Main Application Files -->
    <ComponentGroup Id="ProductComponents" Directory="INSTALLFOLDER">
      <Component Id="MainExecutable" Guid="*">
        <File Id="MainExe" 
              Source="$(var.PublishDir)\TWeight.RS232Bridge.Service.exe" 
              KeyPath="yes" />
      </Component>
      
      <Component Id="AppSettings" Guid="*">
        <File Id="AppSettingsJson" 
              Source="$(var.PublishDir)\appsettings.json" 
              KeyPath="yes" />
        <File Id="AppSettingsProdJson" 
              Source="$(var.PublishDir)\appsettings.Production.json" />
      </Component>
      
      <Component Id="DllFiles" Guid="*">
        <File Id="CoreDll" 
              Source="$(var.PublishDir)\TWeight.RS232Bridge.Core.dll" 
              KeyPath="yes" />
      </Component>
    </ComponentGroup>
    
    <!-- .NET Runtime (Self-contained) -->
    <ComponentGroup Id="RuntimeComponents" Directory="INSTALLFOLDER">
      <!-- WiX จะ scan folder และสร้าง components อัตโนมัติ -->
      <Component Id="RuntimeFiles" Guid="*">
        <File Id="RuntimeFile1" Source="$(var.PublishDir)\*.dll" />
      </Component>
    </ComponentGroup>
    
    <!-- Service Component -->
    <Component Id="ServiceComponent" Directory="INSTALLFOLDER" Guid="*">
      <ServiceInstall Id="ServiceInstaller"
                      Type="ownProcess"
                      Name="TWeightRS232Bridge"
                      DisplayName="TWeight RS232 Bridge"
                      Description="RS232 to WebSocket Bridge for TWeight weighing system"
                      Start="auto"
                      Account="LocalSystem"
                      ErrorControl="normal"
                      Interactive="no"
                      Vital="yes">
        <ServiceDependency Id="Tcpip" />
      </ServiceInstall>
      
      <ServiceControl Id="ServiceControl"
                      Stop="both"
                      Remove="uninstall"
                      Name="TWeightRS232Bridge"
                      Wait="yes" />
    </Component>
    
    <!-- Firewall Rules -->
    <Component Id="FirewallComponent" Directory="INSTALLFOLDER" Guid="*">
      <fire:FirewallException Id="FWException1"
                             Name="TWeight RS232 Bridge HTTP"
                             Port="5080"
                             Protocol="tcp"
                             Scope="any"
                             IgnoreFailure="no"
                             Description="TWeight RS232 Bridge Web Interface" />
      
      <fire:FirewallException Id="FWException2"
                             Name="TWeight RS232 Bridge HTTPS"
                             Port="5443"
                             Protocol="tcp"
                             Scope="any"
                             IgnoreFailure="no"
                             Description="TWeight RS232 Bridge Secure WebSocket" />
    </Component>
    
    <!-- Certificate -->
    <Component Id="CertificateComponent" Directory="CertsFolder" Guid="*">
      <File Id="InstallCertScript" 
            Source="$(var.SourceDir)\certs\install-cert.ps1" 
            KeyPath="yes" />
      <File Id="CertReadme" 
            Source="$(var.SourceDir)\certs\README.md" />
    </Component>
    
    <!-- Start Menu Shortcuts -->
    <Component Id="StartMenuShortcuts" 
               Directory="ApplicationProgramsFolder" 
               Guid="*">
      <Shortcut Id="WebInterfaceShortcut"
                Name="TWeight RS232 Bridge Web Interface"
                Description="Open RS232 Bridge Configuration"
                Target="http://localhost:5080"
                Icon="icon.ico" />
      
      <Shortcut Id="LogsShortcut"
                Name="View Logs"
                Description="Open log folder"
                Target="[LogsFolder]" />
      
      <Shortcut Id="UninstallShortcut"
                Name="Uninstall TWeight RS232 Bridge"
                Description="Uninstall the application"
                Target="[System64Folder]msiexec.exe"
                Arguments="/x [ProductCode]" />
      
      <RemoveFolder Id="ApplicationProgramsFolder" On="uninstall"/>
      <RegistryValue Root="HKCU" 
                     Key="Software\TWeight\RS232Bridge" 
                     Name="installed" 
                     Type="integer" 
                     Value="1" 
                     KeyPath="yes"/>
    </Component>
  </Fragment>
</Wix>
```

#### 2.4 Custom UI Dialog

**สร้าง**: `installer/UI.wxs`

```xml
<?xml version="1.0" encoding="UTF-8"?>
<Wix xmlns="http://wixtoolset.org/schemas/v4/wxs">
  <Fragment>
    <UI Id="CustomUI">
      <!-- Use built-in InstallDir dialog set -->
      <UIRef Id="WixUI_InstallDir" />
      <UIRef Id="WixUI_ErrorProgressText" />
      
      <!-- Skip license dialog -->
      <Publish Dialog="WelcomeDlg" 
               Control="Next" 
               Event="NewDialog" 
               Value="InstallDirDlg">1</Publish>
      
      <!-- Custom welcome message -->
      <Property Id="WIXUI_WELCOMETEXT" 
                Value="This wizard will install TWeight RS232 Bridge on your computer. The application will run as a Windows Service and start automatically when Windows starts." />
      
      <!-- Custom finish message -->
      <Property Id="WIXUI_FINISHTEXT" 
                Value="TWeight RS232 Bridge has been successfully installed and started. You can access the web interface at http://localhost:5080" />
      
      <!-- Branding -->
      <Property Id="WIXUI_BANNERBITMAP" Value="banner.bmp" />
      <Property Id="WIXUI_DIALOGBITMAP" Value="dialog.bmp" />
    </UI>
    
    <!-- Custom property for COM Port -->
    <Property Id="COMPORT" Value="COM1" />
    
    <!-- Custom property for Baud Rate -->
    <Property Id="BAUDRATE" Value="9600" />
    
    <!-- Configuration Dialog -->
    <UI Id="ConfigDialog">
      <Dialog Id="ConfigDlg" Width="370" Height="270" Title="Serial Port Configuration">
        <Control Id="Title" Type="Text" X="15" Y="6" Width="200" Height="15" Transparent="yes" NoPrefix="yes" Text="{\WixUI_Font_Title}Serial Port Settings" />
        
        <Control Id="PortLabel" Type="Text" X="20" Y="60" Width="100" Height="17" Text="COM Port:" />
        <Control Id="PortEdit" Type="Edit" X="120" Y="60" Width="100" Height="17" Property="COMPORT" />
        
        <Control Id="BaudLabel" Type="Text" X="20" Y="80" Width="100" Height="17" Text="Baud Rate:" />
        <Control Id="BaudCombo" Type="ComboBox" X="120" Y="80" Width="100" Height="17" Property="BAUDRATE">
          <ComboBox Property="BAUDRATE">
            <ListItem Text="9600" Value="9600" />
            <ListItem Text="19200" Value="19200" />
            <ListItem Text="38400" Value="38400" />
            <ListItem Text="115200" Value="115200" />
          </ComboBox>
        </Control>
        
        <Control Id="Next" Type="PushButton" X="236" Y="243" Width="56" Height="17" Default="yes" Text="Next">
          <Publish Event="NewDialog" Value="VerifyReadyDlg">1</Publish>
        </Control>
        <Control Id="Back" Type="PushButton" X="180" Y="243" Width="56" Height="17" Text="Back">
          <Publish Event="NewDialog" Value="InstallDirDlg">1</Publish>
        </Control>
        <Control Id="Cancel" Type="PushButton" X="304" Y="243" Width="56" Height="17" Cancel="yes" Text="Cancel">
          <Publish Event="SpawnDialog" Value="CancelDlg">1</Publish>
        </Control>
      </Dialog>
    </UI>
  </Fragment>
</Wix>
```

---

### Phase 3: Build Automation Scripts (Day 3-4)

#### 3.1 Build Script

**สร้าง**: `TWeight.RS232Bridge/build-installer.ps1`

```powershell
#!/usr/bin/env pwsh
# Build TWeight RS232 Bridge MSI Installer

param(
    [string]$Configuration = "Release",
    [string]$Version = "1.0.0",
    [switch]$Clean = $false
)

$ErrorActionPreference = "Stop"
$root = $PSScriptRoot
$publishDir = Join-Path $root "publish"
$installerDir = Join-Path $root "installer"
$outputDir = Join-Path $root "output"

Write-Host "🚀 Building TWeight RS232 Bridge Installer v$Version" -ForegroundColor Cyan
Write-Host "=" * 60

# Clean
if ($Clean -and (Test-Path $publishDir)) {
    Write-Host "🧹 Cleaning previous build..." -ForegroundColor Yellow
    Remove-Item $publishDir -Recurse -Force
    Remove-Item $outputDir -Recurse -Force -ErrorAction SilentlyContinue
}

# Step 1: Publish .NET Application (Self-contained)
Write-Host "`n📦 Step 1: Publishing .NET Application..." -ForegroundColor Green
Push-Location (Join-Path $root "src\TWeight.RS232Bridge.Service")
try {
    dotnet publish `
        -c $Configuration `
        -r win-x64 `
        --self-contained true `
        -p:PublishSingleFile=false `
        -p:PublishTrimmed=false `
        -p:Version=$Version `
        -o $publishDir `
        /p:DebugType=None `
        /p:DebugSymbols=false
    
    if ($LASTEXITCODE -ne 0) {
        throw "dotnet publish failed"
    }
    
    Write-Host "✅ Publish completed: $publishDir" -ForegroundColor Green
}
finally {
    Pop-Location
}

# Step 2: Copy additional files
Write-Host "`n📁 Step 2: Copying additional files..." -ForegroundColor Green

# Copy certs folder
$certsSrc = Join-Path $root "certs"
$certsDest = Join-Path $publishDir "certs"
if (Test-Path $certsSrc) {
    Copy-Item $certsSrc -Destination $certsDest -Recurse -Force
    Write-Host "  ✓ Copied certificates" -ForegroundColor Gray
}

# Copy scripts
$scriptsSrc = Join-Path $root "scripts"
$scriptsDest = Join-Path $publishDir "scripts"
if (Test-Path $scriptsSrc) {
    Copy-Item $scriptsSrc -Destination $scriptsDest -Recurse -Force
    Write-Host "  ✓ Copied scripts" -ForegroundColor Gray
}

# Copy wwwroot (if exists)
$wwwrootSrc = Join-Path $root "src\TWeight.RS232Bridge.Service\wwwroot"
$wwwrootDest = Join-Path $publishDir "wwwroot"
if (Test-Path $wwwrootSrc) {
    Copy-Item $wwwrootSrc -Destination $wwwrootDest -Recurse -Force
    Write-Host "  ✓ Copied web files" -ForegroundColor Gray
}

# Copy README
Copy-Item (Join-Path $root "README.md") $publishDir -Force
Write-Host "  ✓ Copied README" -ForegroundColor Gray

# Step 3: Create heat file (auto-generate file components)
Write-Host "`n🔥 Step 3: Generating WiX component definitions..." -ForegroundColor Green

$heatOutput = Join-Path $installerDir "GeneratedComponents.wxs"
& heat.exe dir $publishDir `
    -cg RuntimeComponents `
    -gg -sfrag -srd -sreg `
    -dr INSTALLFOLDER `
    -var "var.PublishDir" `
    -out $heatOutput

if ($LASTEXITCODE -ne 0) {
    throw "heat.exe failed"
}

Write-Host "✅ Components generated: $heatOutput" -ForegroundColor Green

# Step 4: Build MSI
Write-Host "`n🔨 Step 4: Building MSI package..." -ForegroundColor Green

New-Item -ItemType Directory -Path $outputDir -Force | Out-Null

Push-Location $installerDir
try {
    # Compile
    & candle.exe `
        -dPublishDir=$publishDir `
        -dVersion=$Version `
        -dSourceDir=$root `
        -arch x64 `
        -ext WixUtilExtension `
        -ext WixFirewallExtension `
        -ext WixUIExtension `
        Product.wxs UI.wxs GeneratedComponents.wxs `
        -o (Join-Path $outputDir "obj\")
    
    if ($LASTEXITCODE -ne 0) {
        throw "candle.exe failed"
    }
    
    # Link
    $msiOutput = Join-Path $outputDir "TWeightRS232Bridge-Setup-v$Version.msi"
    & light.exe `
        -ext WixUtilExtension `
        -ext WixFirewallExtension `
        -ext WixUIExtension `
        -spdb `
        -sice:ICE61 `
        (Join-Path $outputDir "obj\*.wixobj") `
        -o $msiOutput
    
    if ($LASTEXITCODE -ne 0) {
        throw "light.exe failed"
    }
    
    Write-Host "✅ MSI created: $msiOutput" -ForegroundColor Green
    
    # Get file size
    $fileSize = (Get-Item $msiOutput).Length / 1MB
    Write-Host "   Size: $([math]::Round($fileSize, 2)) MB" -ForegroundColor Gray
}
finally {
    Pop-Location
}

# Step 5: Sign the MSI (optional)
if ($env:SIGN_CERTIFICATE) {
    Write-Host "`n🔏 Step 5: Signing MSI..." -ForegroundColor Green
    # Code signing logic here
}

Write-Host "`n" + ("=" * 60)
Write-Host "✨ Build completed successfully!" -ForegroundColor Green
Write-Host "📦 Output: $outputDir" -ForegroundColor Cyan
Write-Host "`nTo install, run:" -ForegroundColor Yellow
Write-Host "  msiexec /i `"$msiOutput`" /l*v install.log" -ForegroundColor White
```

#### 3.2 Certificate Installation Script

**สร้าง**: `TWeight.RS232Bridge/certs/install-cert.ps1`

```powershell
#!/usr/bin/env pwsh
# Auto-generate and install SSL certificate for TWeight RS232 Bridge

param(
    [string]$CertName = "TWeight RS232 Bridge",
    [string]$DnsName = "localhost",
    [int]$ValidDays = 3650
)

$ErrorActionPreference = "Stop"

Write-Host "🔐 Installing SSL Certificate for TWeight RS232 Bridge" -ForegroundColor Cyan

# Check if running as Administrator
$isAdmin = ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) {
    Write-Error "This script must be run as Administrator"
    exit 1
}

# Check if certificate already exists
$existingCert = Get-ChildItem -Path Cert:\LocalMachine\My | Where-Object {
    $_.Subject -eq "CN=$CertName" -and $_.NotAfter -gt (Get-Date)
}

if ($existingCert) {
    Write-Host "✅ Certificate already exists and is valid" -ForegroundColor Green
    Write-Host "   Thumbprint: $($existingCert.Thumbprint)" -ForegroundColor Gray
    Write-Host "   Expires: $($existingCert.NotAfter)" -ForegroundColor Gray
    
    # Bind to port 5443
    $binding = netsh http show sslcert ipport=0.0.0.0:5443
    if ($binding -notmatch $existingCert.Thumbprint) {
        Write-Host "🔗 Binding certificate to port 5443..." -ForegroundColor Yellow
        netsh http add sslcert ipport=0.0.0.0:5443 certhash=$($existingCert.Thumbprint) appid='{12345678-90AB-CDEF-1234-567890ABCDEF}'
    }
    
    exit 0
}

# Generate new self-signed certificate
Write-Host "📜 Generating new self-signed certificate..." -ForegroundColor Yellow

try {
    $cert = New-SelfSignedCertificate `
        -Subject "CN=$CertName" `
        -DnsName $DnsName, "127.0.0.1", "::1" `
        -KeyAlgorithm RSA `
        -KeyLength 2048 `
        -NotBefore (Get-Date) `
        -NotAfter (Get-Date).AddDays($ValidDays) `
        -CertStoreLocation "Cert:\LocalMachine\My" `
        -FriendlyName $CertName `
        -HashAlgorithm SHA256 `
        -KeyUsage DigitalSignature, KeyEncipherment `
        -TextExtension @("2.5.29.37={text}1.3.6.1.5.5.7.3.1") `
        -Type SSLServerAuthentication
    
    Write-Host "✅ Certificate generated successfully" -ForegroundColor Green
    Write-Host "   Thumbprint: $($cert.Thumbprint)" -ForegroundColor Gray
    
    # Export to Trusted Root (for development)
    $rootStore = New-Object System.Security.Cryptography.X509Certificates.X509Store(
        "Root", "LocalMachine")
    $rootStore.Open("ReadWrite")
    $rootStore.Add($cert)
    $rootStore.Close()
    
    Write-Host "✅ Added to Trusted Root store" -ForegroundColor Green
    
    # Bind to HTTPS port
    Write-Host "🔗 Binding certificate to port 5443..." -ForegroundColor Yellow
    $appId = "{12345678-90AB-CDEF-1234-567890ABCDEF}"
    
    # Remove existing binding if any
    netsh http delete sslcert ipport=0.0.0.0:5443 2>$null
    
    # Add new binding
    $result = netsh http add sslcert ipport=0.0.0.0:5443 certhash=$($cert.Thumbprint) appid=$appId
    
    if ($LASTEXITCODE -eq 0) {
        Write-Host "✅ Certificate bound to port 5443" -ForegroundColor Green
    } else {
        Write-Warning "Failed to bind certificate: $result"
    }
    
    # Save certificate info
    $certInfo = @{
        Thumbprint = $cert.Thumbprint
        Subject = $cert.Subject
        Issuer = $cert.Issuer
        NotBefore = $cert.NotBefore
        NotAfter = $cert.NotAfter
        DnsNames = $cert.DnsNameList.Unicode
    }
    
    $certInfoPath = Join-Path $PSScriptRoot "certificate-info.json"
    $certInfo | ConvertTo-Json | Set-Content $certInfoPath
    
    Write-Host "📄 Certificate info saved to: $certInfoPath" -ForegroundColor Gray
    
    Write-Host "`n✨ SSL Certificate installation completed!" -ForegroundColor Green
    
} catch {
    Write-Error "Failed to generate certificate: $_"
    exit 1
}
```

---

### Phase 4: Testing & Validation (Day 4-5)

#### 4.1 Test Plan

**สร้าง**: `TWeight.RS232Bridge/TESTING_CHECKLIST.md`

```markdown
# MSI Installer Testing Checklist

## Pre-Installation Tests
- [ ] ไฟล์ MSI มีขนาดเหมาะสม (< 100 MB)
- [ ] Double-click MSI แล้วเปิด Installer wizard
- [ ] UI แสดงข้อความถูกต้อง (ภาษา, รูปภาพ)
- [ ] ยกเลิกการติดตั้งทำงานได้

## Installation Tests
- [ ] เลือก Install Directory ได้
- [ ] แสดง Progress bar ถูกต้อง
- [ ] ติดตั้งเสร็จไม่มี Error
- [ ] Service ถูกสร้างและเริ่มทำงานอัตโนมัติ
- [ ] Firewall rules ถูกเพิ่ม
- [ ] SSL Certificate ถูกสร้างและ bind
- [ ] Start Menu shortcuts ถูกสร้าง
- [ ] Program Files มีไฟล์ครบถ้วน

## Service Tests
- [ ] Service status: Running
- [ ] เปิดเครื่องใหม่ Service เริ่มอัตโนมัติ
- [ ] Web UI เข้าได้ที่ http://localhost:5080
- [ ] WebSocket เชื่อมต่อได้
- [ ] Log files ถูกสร้างใน logs folder
- [ ] อ่าน Serial Port ได้ (ถ้ามี device)

## Uninstallation Tests
- [ ] Uninstall ผ่าน Programs & Features
- [ ] Service ถูกหยุดและลบ
- [ ] Firewall rules ถูกลบ
- [ ] Program Files ถูกลบ
- [ ] Registry entries ถูกลบ
- [ ] Start Menu shortcuts ถูกลบ
- [ ] Config files ใน ProgramData (optional: ถามก่อนลบ)

## Upgrade Tests
- [ ] ติดตั้ง version เก่า
- [ ] ติดตั้ง version ใหม่ทับ
- [ ] Config ไม่หาย
- [ ] Service update สำเร็จ

## Edge Cases
- [ ] ติดตั้งบน Windows 10
- [ ] ติดตั้งบน Windows 11
- [ ] ติดตั้งบน Windows Server 2019/2022
- [ ] ติดตั้งโดย User ธรรมดา (ต้อง UAC prompt)
- [ ] ติดตั้งซ้อน version เดิม (ต้อง error)
- [ ] พอร์ต 5080 ถูกใช้งานอยู่
```

---

### Phase 5: Documentation & Deployment (Day 5-7)

#### 5.1 User Manual

**สร้าง**: `TWeight.RS232Bridge/INSTALLATION_GUIDE.md`

```markdown
# คู่มือการติดตั้ง TWeight RS232 Bridge

## ความต้องการระบบ

- **ระบบปฏิบัติการ**: Windows 10 (64-bit) ขึ้นไป
- **RAM**: 512 MB ขึ้นไป
- **พื้นที่ว่าง**: 200 MB
- **สิทธิ์**: Administrator privileges
- **พอร์ต**: 5080 (HTTP), 5443 (HTTPS/WebSocket)

## การติดตั้ง

### ขั้นตอนที่ 1: ดาวน์โหลด

ดาวน์โหลดไฟล์ `TWeightRS232Bridge-Setup-v1.0.0.msi`

### ขั้นตอนที่ 2: เรียกใช้ Installer

1. Double-click ไฟล์ MSI
2. คลิก "Next" ในหน้า Welcome
3. เลือกตำแหน่งติดตั้ง (ค่าเริ่มต้น: C:\Program Files\TWeight\RS232Bridge)
4. คลิก "Install"
5. รอจนติดตั้งเสร็จ (ประมาณ 1-2 นาที)

### ขั้นตอนที่ 3: ตรวจสอบการติดตั้ง

1. เปิด Services (กด Win+R, พิมพ์ `services.msc`)
2. ค้นหา "TWeight RS232 Bridge"
3. ตรวจสอบว่า Status = "Running"

### ขั้นตอนที่ 4: เข้าใช้งาน Web Interface

1. เปิดเว็บเบราว์เซอร์
2. ไปที่ http://localhost:5080
3. ตั้งค่า COM Port และ Baud Rate
4. คลิก "Start" เพื่อเริ่มรับข้อมูล

## การถอนการติดตั้ง

### วิธีที่ 1: Programs & Features
1. เปิด Control Panel
2. ไปที่ Programs > Programs and Features
3. เลือก "TWeight RS232 Bridge"
4. คลิก "Uninstall"

### วิธีที่ 2: Start Menu
1. Start Menu > TWeight RS232 Bridge > Uninstall

### วิธีที่ 3: Command Line
```cmd
msiexec /x {ProductCode} /qn
```

## การแก้ไขปัญหา

### Service ไม่เริ่มทำงาน
```powershell
# ตรวจสอบ Event Log
Get-EventLog -LogName Application -Source "TWeight*" -Newest 10

# เริ่ม Service ด้วยตนเอง
Start-Service TWeightRS232Bridge
```

### เข้า Web UI ไม่ได้
1. ตรวจสอบ Firewall
2. ตรวจสอบว่าพอร์ต 5080 ไม่ถูกใช้งาน
   ```cmd
   netstat -ano | findstr :5080
   ```

### อ่าน Serial Port ไม่ได้
1. ตรวจสอบว่า COM Port ถูกต้อง (Device Manager)
2. ตรวจสอบ Baud Rate ตรงกับเครื่องชั่ง
3. ตรวจสอบสาย RS232 เชื่อมต่อดี

## ติดต่อสนับสนุน
- GitHub: https://github.com/natthakhacha/Tweightv3
- Email: support@tweight.com
```

#### 5.2 Release Checklist

**สร้าง**: `TWeight.RS232Bridge/RELEASE_CHECKLIST.md`

```markdown
# Release Checklist

## Pre-Release
- [ ] อัพเดท version ใน `.csproj` files
- [ ] อัพเดท CHANGELOG.md
- [ ] อัพเดท README.md
- [ ] Run unit tests
- [ ] Run integration tests
- [ ] Test on clean Windows 10 VM
- [ ] Test on clean Windows 11 VM
- [ ] Test upgrade from previous version
- [ ] Code review completed
- [ ] Security scan completed

## Build
- [ ] Clean build environment
- [ ] Run `build-installer.ps1 -Version X.X.X -Clean`
- [ ] Verify MSI file size
- [ ] Test MSI on clean VM
- [ ] Sign MSI with code signing certificate (production)

## Release
- [ ] Create Git tag `vX.X.X`
- [ ] Push tag to GitHub
- [ ] Create GitHub Release
- [ ] Upload MSI to GitHub Releases
- [ ] Update download links in README
- [ ] Announce on website/social media

## Post-Release
- [ ] Monitor error reports
- [ ] Update documentation if needed
- [ ] Plan next version features
```

---

## 📊 ผลลัพธ์ที่คาดหวัง

### ไฟล์ MSI ที่ได้

```
TWeightRS232Bridge-Setup-v1.0.0.msi
├── Size: ~80-100 MB (รวม .NET Runtime)
├── Features:
│   ├── ✅ Self-contained (.NET 8.0 Runtime included)
│   ├── ✅ Windows Service auto-start
│   ├── ✅ SSL Certificate auto-generation
│   ├── ✅ Firewall rules configuration
│   ├── ✅ URL ACL configuration
│   ├── ✅ Start Menu shortcuts
│   └── ✅ Clean uninstallation
└── Installation time: ~2-3 minutes
```

### โครงสร้างหลังติดตั้ง

```
C:\Program Files\TWeight\RS232Bridge\
├── TWeight.RS232Bridge.Service.exe
├── appsettings.json
├── appsettings.Production.json
├── *.dll (runtime files)
├── certs\
│   ├── install-cert.ps1
│   ├── certificate-info.json
│   └── README.md
├── scripts\
├── logs\
└── wwwroot\

C:\ProgramData\TWeight\RS232Bridge\
└── config\
    └── user-config.json
```

---

## 🔧 เครื่องมือที่ต้องใช้

1. **Visual Studio 2022** (หรือ VS Build Tools)
2. **.NET 8.0 SDK**
3. **WiX Toolset v4** - https://wixtoolset.org/
4. **PowerShell 7+**
5. **Git**
6. **(Optional) Code Signing Certificate** - สำหรับ production

---

## 💡 Best Practices & Tips

### 1. Versioning
- ใช้ Semantic Versioning (MAJOR.MINOR.PATCH)
- อัพเดท version ใน 4 ที่พร้อมกัน:
  - `.csproj` → `<Version>`
  - WiX → `<Product Version="">`
  - Assembly → `AssemblyVersion`
  - Installer filename

### 2. Testing
- ทดสอบบน Clean Windows VM ทุกครั้ง
- ทดสอบทั้ง install, upgrade, และ uninstall
- เก็บ install log: `msiexec /i setup.msi /l*v install.log`

### 3. Digital Signature
สำหรับ production ควร sign ด้วย code signing certificate:
```powershell
signtool.exe sign /f certificate.pfx /p password /t http://timestamp.digicert.com /v installer.msi
```

### 4. Silent Installation
รองรับ silent install สำหรับ deployment:
```cmd
msiexec /i TWeightRS232Bridge-Setup.msi /qn /norestart
```

### 5. Logging
Service ควร log ไปที่ ProgramData:
```
C:\ProgramData\TWeight\RS232Bridge\logs\
```

---

## 🚀 Quick Start Commands

### Build MSI
```powershell
cd TWeight.RS232Bridge
.\build-installer.ps1 -Version 1.0.0 -Clean
```

### Test Install
```powershell
# Install with log
msiexec /i output\TWeightRS232Bridge-Setup-v1.0.0.msi /l*v install.log

# Check service
Get-Service TWeightRS232Bridge

# View logs
Get-Content "C:\Program Files\TWeight\RS232Bridge\logs\bridge-*.log" -Tail 50
```

### Test Uninstall
```powershell
# Get product code
$product = Get-WmiObject Win32_Product | Where-Object {$_.Name -like "*TWeight*"}
# Uninstall
msiexec /x $product.IdentifyingNumber /qn
```

---

## 📚 เอกสารเพิ่มเติม

- [WiX Documentation](https://wixtoolset.org/docs/)
- [Windows Service Best Practices](https://learn.microsoft.com/en-us/dotnet/core/extensions/windows-service)
- [MSI Installation](https://learn.microsoft.com/en-us/windows/win32/msi/)
- [Code Signing](https://learn.microsoft.com/en-us/windows/win32/seccrypto/cryptography-tools)

---

## ✅ Checklist สรุป

- [ ] ตั้งค่า Windows Service support ใน .csproj
- [ ] สร้าง WiX Installer Project
- [ ] เขียน Product.wxs (main installer definition)
- [ ] เขียน UI.wxs (custom dialogs)
- [ ] สร้าง build-installer.ps1
- [ ] สร้าง install-cert.ps1
- [ ] ทดสอบบน Clean Windows VM
- [ ] เขียนเอกสาร INSTALLATION_GUIDE.md
- [ ] Setup CI/CD pipeline (GitHub Actions)
- [ ] เตรียม Code Signing Certificate (production)

---

**หมายเหตุ**: แผนนี้เป็น high-level overview สามารถปรับแต่งได้ตามความเหมาะสมของโครงการ
