# 🚀 Quick Start - Windows Service & MSI Installer

สวัสดีครับ! ยินดีต้อนรับสู่ระบบสร้าง Windows Service และ MSI Installer สำหรับ TWeight RS232 Bridge

## 📋 ข้อมูลที่สำคัญ

### ไฟล์ที่เพิ่มเข้ามา

```
TWeight.RS232Bridge/
├── WINDOWS_SERVICE_MSI_PLAN.md      # 📖 แผนงานโดยละเอียด
├── version.json                     # 📦 ข้อมูลเวอร์ชัน (auto-updated)
├── build-installer.ps1              # 🔨 Build script with auto-version
├── init-installer.ps1               # 🔧 Initialize environment
├── scripts/
│   └── version.ps1                  # 🎯 Version management
├── installer/
│   ├── Product.wxs                  # WiX product definition
│   ├── UI.wxs                       # WiX custom UI
│   └── GeneratedComponents.wxs      # Auto-generated (heat.exe)
└── certs/
    └── install-cert.ps1             # 🔐 SSL cert auto-generation
```

### Features ที่เพิ่มเข้ามา

✅ **Version Control System**
- Semantic Versioning (MAJOR.MINOR.PATCH)
- Auto-increment PATCH ทุกครั้ง build
- Manual MINOR/MAJOR override
- Automatic changelog generation
- Build number tracking

✅ **Smart Upgrade Logic**
- PATCH updates: In-place upgrade
- MINOR updates: In-place upgrade
- MAJOR updates: Full reinstall
- Downgrade prevention

✅ **Automated Build Process**
- One-command build: `.\build-installer.ps1`
- Auto version bumping
- Self-contained .NET 8.0 Runtime
- Component auto-generation (heat.exe)
- Build report generation

## 🚀 เริ่มต้นใช้งาน (3 ขั้นตอน)

### ขั้นตอนที่ 1: เตรียม Environment

```powershell
cd TWeight.RS232Bridge
.\init-installer.ps1 -Install
```

**ตรวจสอบ prerequisites:**
- PowerShell 7+
- .NET 8.0 SDK
- WiX Toolset v4 (https://wixtoolset.org/)
- Git

### ขั้นตอนที่ 2: อัพเดทเวอร์ชัน (ถ้าต้องการ)

```powershell
# Auto-increment PATCH (ค่าเริ่มต้น)
.\scripts\version.ps1

# Increment MINOR
.\scripts\version.ps1 -Minor

# Increment MAJOR
.\scripts\version.ps1 -Major

# Set explicit version
.\scripts\version.ps1 -Version "1.1.0" -Message "Added WebSocket enhancements"
```

### ขั้นตอนที่ 3: สร้าง MSI Installer

```powershell
# Build with auto PATCH increment
.\build-installer.ps1

# Build with MINOR increment
.\build-installer.ps1 -Minor

# Full clean build
.\build-installer.ps1 -Clean

# Build with code signing (production)
.\build-installer.ps1 -Sign -SignCertPath "cert.pfx" -SignCertPassword "password"
```

**ผลลัพธ์:**
```
output/
├── TWeightRS232Bridge-Setup-v1.0.0.msi
├── BUILD_REPORT.txt
└── obj/ (WiX build cache)
```

## 📊 Version Management Flow

```
┌─────────────────────────────────────┐
│ Modify source code                  │
└──────────────┬──────────────────────┘
               ↓
┌─────────────────────────────────────┐
│ Run: .\build-installer.ps1          │
│ (Auto-increment PATCH)              │
└──────────────┬──────────────────────┘
               ↓
┌──────────────────────────────────────────────┐
│ version.ps1 script:                          │
│ - Update .csproj versions                    │
│ - Update version.json                        │
│ - Update CHANGELOG.md                        │
│ - Increment build number                     │
└──────────────┬───────────────────────────────┘
               ↓
┌──────────────────────────────────────────────┐
│ build-installer.ps1:                         │
│ - Publish .NET app (self-contained)          │
│ - Generate WiX components (heat.exe)         │
│ - Compile & link MSI (candle + light)        │
│ - Generate build report                      │
│ - (Optional) Sign MSI                        │
└──────────────┬───────────────────────────────┘
               ↓
┌─────────────────────────────────────┐
│ Output: TWeightRS232Bridge-*.msi    │
│ Ready for distribution              │
└─────────────────────────────────────┘
```

## 🔄 Update Scenarios

### Scenario 1: Bug Fix (PATCH)

```powershell
# Modify code to fix bug
# ...

# Build with auto PATCH increment
.\build-installer.ps1

# Result: v1.0.0 → v1.0.1
# Existing installations auto-upgrade
```

### Scenario 2: New Feature (MINOR)

```powershell
# Add new feature
# ...

# Build with MINOR increment
.\build-installer.ps1 -Minor -Message "Added new sensor support"

# Result: v1.0.1 → v1.1.0
# Existing installations auto-upgrade, config preserved
```

### Scenario 3: Major Release (MAJOR)

```powershell
# Major refactoring or breaking changes
# ...

# Build with MAJOR increment
.\build-installer.ps1 -Major -Message "Complete rewrite of serial protocol"

# Result: v1.1.0 → v2.0.0
# Existing installations require manual reinstall
```

## 📦 Installation & Testing

### Install MSI

```powershell
msiexec /i output\TWeightRS232Bridge-Setup-v1.0.0.msi
# or with logging
msiexec /i output\TWeightRS232Bridge-Setup-v1.0.0.msi /l*v install.log
```

### Verify Installation

```powershell
# Check service status
Get-Service TWeightRS232Bridge

# View service logs
Get-Content "C:\Program Files\TWeight\RS232Bridge\logs\bridge-*.log" -Tail 50

# Test web interface
Start-Process "http://localhost:5080"
```

### Uninstall

```powershell
# Via Control Panel
appwiz.cpl

# Or via command line
msiexec /x output\TWeightRS232Bridge-Setup-v1.0.0.msi
```

## 🔧 Troubleshooting

### WiX Toolset ไม่พบ

```powershell
# Install WiX Toolset v4
# https://wixtoolset.org/

# หรือ via package manager
choco install wixtoolset
# or
winget install -e --id WixToolset.WixToolset
```

### .NET 8.0 ไม่พบ

```powershell
# Install .NET 8.0 SDK
# https://dotnet.microsoft.com/download

# ตรวจสอบ version
dotnet --list-sdks
```

### PowerShell 7 ไม่พบ

```powershell
# Install PowerShell Core
# https://github.com/PowerShell/PowerShell/releases

# ตรวจสอบ version
$PSVersionTable.PSVersion
```

### MSI Build Failed

```powershell
# ดูข้อความ error ใน console
# Clean and retry
.\build-installer.ps1 -Clean

# ดู verbose output
$DebugPreference = 'Continue'
.\build-installer.ps1
```

## 📚 Documentation

- **[WINDOWS_SERVICE_MSI_PLAN.md](WINDOWS_SERVICE_MSI_PLAN.md)** - แผนงานโดยละเอียด
- **[README.md](README.md)** - ข้อมูลทั่วไปของ project

## 🎯 ขั้นตอนถัดไป

### ที่ทำเสร็จแล้ว ✅
- [x] Version control system
- [x] Auto-version bumping scripts
- [x] Upgrade/downgrade logic
- [x] WiX installer definition
- [x] Build automation

### ที่ต้องทำต่อ (Optional)
- [ ] Create CI/CD pipeline (GitHub Actions)
- [ ] Setup code signing (production)
- [ ] Create installer branding assets
- [ ] Test on multiple Windows versions
- [ ] Create video tutorial

## 💡 Tips

1. **Always test new MSI on clean VM** - ส่วนประสิทธิ์ software deployment
2. **Keep version.json in git** - เพื่อทำให้ history ชัดเจน
3. **Review CHANGELOG before release** - ตรวจสอบความถูกต้อง
4. **Use -SkipCertificate for testing** - เพื่อเร่ว build time
5. **Sign in production** - เพิ่มความน่าเชื่อถือให้ installer

## 🆘 ต้องการความช่วยเหลือ?

1. ดู WINDOWS_SERVICE_MSI_PLAN.md ส่วน Troubleshooting
2. Check build logs: `output/BUILD_REPORT.txt`
3. View service logs: `C:\Program Files\TWeight\RS232Bridge\logs\`
4. GitHub Issues: https://github.com/natthakhacha/Tweightv3

---

**เริ่มต้น**: ให้รัน `.\init-installer.ps1` และตามขั้นตอนต่อไปนี้!

**Happy Building! 🚀**
