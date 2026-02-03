# 📝 อัพเดทแผนงาน TWeight.RS232Bridge MSI Installer v1.1

**วันที่**: 31 January 2026  
**สถานะ**: ✅ Phase 2 & 3 เสร็จแล้ว - พร้อมเริ่มสร้างระบบติดตั้ง

---

## 🎯 อัพเดทใหม่ที่เพิ่มเข้ามา

### 1️⃣ Version Control System ที่ครบครัน

#### ไฟล์ใหม่:
- **`version.ps1`** - Semantic versioning management
- **`build-installer.ps1`** - Enhanced build with auto-version bump
- **`init-installer.ps1`** - Environment initialization
- **`version.json`** - Version source of truth
- **`QUICK_START.md`** - User quick reference

#### Features:
```
✅ Auto-increment PATCH version ทุกครั้ง build
✅ Manual MINOR/MAJOR override
✅ Auto-update .csproj files
✅ Auto-generate CHANGELOG entries
✅ Track build number & history
✅ Prevent downgrade to older versions
✅ In-place updates (not full reinstall)
```

### 2️⃣ WiX MSI Installer Definition

#### ไฟล์:
- **`installer/Product.wxs`** - Complete MSI definition
- **`installer/UI.wxs`** - Custom UI dialogs

#### Capabilities:
```
✅ Windows Service registration (ownProcess, LocalSystem)
✅ Auto-start on system boot
✅ Upgrade logic (PATCH/MINOR in-place, MAJOR reinstall)
✅ Firewall rule configuration (ports 5080, 5443)
✅ URL ACL setup for HTTP.SYS
✅ SSL certificate auto-generation
✅ Service lifecycle management (start/stop/restart)
✅ Clean uninstallation
✅ Start Menu shortcuts & Registry entries
```

### 3️⃣ Build Automation Infrastructure

#### Scripts:
```powershell
# Version Management
.\scripts\version.ps1              # Update versions
.\scripts\version.ps1 -Minor       # Increment MINOR
.\scripts\version.ps1 -Major       # Increment MAJOR

# Build Process
.\build-installer.ps1              # Build with auto PATCH increment
.\build-installer.ps1 -Minor       # Build with MINOR increment
.\build-installer.ps1 -Clean       # Clean build
.\build-installer.ps1 -Sign        # Sign with certificate

# Environment
.\init-installer.ps1               # Check prerequisites
.\init-installer.ps1 -Install      # Restore packages
.\init-installer.ps1 -Clean        # Clean artifacts
```

### 4️⃣ Updated .csproj Configuration

```xml
<!-- Enhanced PropertyGroup -->
<TargetFramework>net8.0-windows</TargetFramework>
<RuntimeIdentifier>win-x64</RuntimeIdentifier>
<SelfContained>true</SelfContained>

<!-- Comprehensive version info -->
<Version>1.0.0</Version>
<AssemblyVersion>1.0.0.0</AssemblyVersion>
<FileVersion>1.0.0.0</FileVersion>
<InformationalVersion>1.0.0 (Build #1)</InformationalVersion>

<!-- Company metadata -->
<Company>TWeight</Company>
<Product>TWeight RS232 Bridge</Product>
<Copyright>Copyright © 2026 TWeight</Copyright>
```

---

## 📊 Version Management Workflow

```
CODE CHANGE
    ↓
RUN: .\build-installer.ps1
    ↓
version.ps1 EXECUTES
├─ Update version.json
├─ Update .csproj files
├─ Update CHANGELOG.md
└─ Increment build number
    ↓
build-installer.ps1 CONTINUES
├─ Publish .NET (self-contained)
├─ Generate WiX components (heat.exe)
├─ Compile & link MSI (candle + light)
├─ Generate build report
└─ (Optional) Sign MSI
    ↓
OUTPUT: TWeightRS232Bridge-Setup-v*.msi
```

---

## 🚀 ขั้นตอนเริ่มต้น (Getting Started)

### Step 1: Initialize Environment

```powershell
cd TWeight.RS232Bridge
.\init-installer.ps1 -Install
```

**ตรวจสอบ:**
- [ ] PowerShell 7+ installed
- [ ] .NET 8.0 SDK available
- [ ] WiX Toolset v4 installed
- [ ] Git initialized
- [ ] NuGet packages restored

### Step 2: Build First MSI

```powershell
# First build - creates v1.0.0
.\build-installer.ps1
```

**Output:**
```
output/
├── TWeightRS232Bridge-Setup-v1.0.0.msi
├── BUILD_REPORT.txt
└── obj/
```

### Step 3: Test Installation

```powershell
# Silent install
msiexec /i output\TWeightRS232Bridge-Setup-v1.0.0.msi /qn

# Or with logging
msiexec /i output\TWeightRS232Bridge-Setup-v1.0.0.msi /l*v install.log

# Verify service
Get-Service TWeightRS232Bridge

# Test web UI
Start-Process "http://localhost:5080"
```

---

## 📋 Version Update Examples

### Example 1: Bug Fix (PATCH)

```powershell
# Edit code to fix bug...

# Build (auto-increments PATCH)
.\build-installer.ps1

# Result:
# v1.0.0 (Build #1) → v1.0.1 (Build #2)
# Existing installations auto-upgrade
```

### Example 2: New Feature (MINOR)

```powershell
# Add new feature...

# Build with MINOR increment
.\build-installer.ps1 -Minor -Message "Added sensor auto-detection"

# Result:
# v1.0.1 (Build #5) → v1.1.0 (Build #6)
# Existing installations auto-upgrade, config preserved
```

### Example 3: Major Release (MAJOR)

```powershell
# Major refactoring...

# Build with MAJOR increment
.\build-installer.ps1 -Major -Message "Complete protocol rewrite"

# Result:
# v1.1.0 (Build #10) → v2.0.0 (Build #11)
# Existing installations require manual reinstall
```

---

## 🔄 Upgrade Behavior Matrix

| Version Change | Type | Behavior | Service | Config |
|---|---|---|---|---|
| 1.0.0 → 1.0.1 | PATCH | Auto upgrade | Restart | Preserved |
| 1.0.0 → 1.1.0 | MINOR | Auto upgrade | Restart | Preserved |
| 1.0.0 → 2.0.0 | MAJOR | Reinstall | Restart | Ask user |
| 1.0.1 → 1.0.0 | Downgrade | BLOCKED | None | None |

---

## 📁 Project Structure

```
TWeight.RS232Bridge/
├── 📖 WINDOWS_SERVICE_MSI_PLAN.md    (Detailed plan)
├── 📖 QUICK_START.md                  (Quick reference)
├── 📖 UPDATE.md                       (This file)
├── 📦 version.json                    (Version tracking)
├── 🔨 build-installer.ps1             (Build script)
├── 🔧 init-installer.ps1              (Init script)
├── scripts/
│   ├── version.ps1                    (Version management)
│   ├── generate-ssl-cert.ps1          (SSL generation)
│   └── update-version.js              (Node.js version update)
├── installer/
│   ├── Product.wxs                    (MSI definition)
│   ├── UI.wxs                         (UI dialogs)
│   └── GeneratedComponents.wxs        (Auto-generated files)
├── certs/
│   ├── install-cert.ps1               (Certificate setup)
│   └── README.md
├── src/
│   ├── TWeight.RS232Bridge.Service/
│   │   └── TWeight.RS232Bridge.Service.csproj (Updated)
│   └── TWeight.RS232Bridge.Core/
├── publish/                           (Build output)
└── output/                            (MSI output)
```

---

## ✅ Checklist - Phase 2 & 3 Complete

### Version Management
- [x] Semantic versioning system implemented
- [x] Auto-version bumping script (version.ps1)
- [x] version.json for tracking
- [x] CHANGELOG auto-generation
- [x] Build number tracking
- [x] Multiple version handling (PATCH/MINOR/MAJOR)

### Build Automation
- [x] Enhanced build-installer.ps1
- [x] Init script (init-installer.ps1)
- [x] WiX Product.wxs with upgrade logic
- [x] WiX UI.wxs with branding
- [x] .csproj configuration update
- [x] Build report generation

### Deployment Support
- [x] Service lifecycle management (start/stop/restart)
- [x] Firewall rules (HTTP 5080, HTTPS 5443)
- [x] SSL certificate auto-generation
- [x] URL ACL configuration
- [x] Upgrade/downgrade logic
- [x] Clean uninstallation

### Documentation
- [x] WINDOWS_SERVICE_MSI_PLAN.md (comprehensive)
- [x] QUICK_START.md (quick reference)
- [x] Inline script documentation
- [x] Version control explanation

---

## 🎯 Next Phase: Testing & Deployment

### Phase 4: Testing (Week 2)
```
- [ ] Test on Windows 10 (clean VM)
- [ ] Test on Windows 11 (clean VM)
- [ ] Test on Windows Server 2022 (clean VM)
- [ ] Test install → upgrade → uninstall flow
- [ ] Test downgrade prevention
- [ ] Test firewall configuration
- [ ] Test SSL certificate setup
- [ ] Test web UI accessibility
- [ ] Test service auto-start
```

### Phase 5: Production Release (Week 3)
```
- [ ] Code sign certificate (optional for production)
- [ ] Create GitHub release tags
- [ ] Upload MSI to GitHub Releases
- [ ] Update README with download links
- [ ] Create release notes
- [ ] Monitor error reports
```

---

## 💡 Key Improvements Over Initial Plan

| Aspect | Before | After | Benefit |
|--------|--------|-------|---------|
| Version Bumping | Manual | Auto | Consistency, less error |
| Build Process | Multi-step | One-command | Faster, easier |
| Update Strategy | Full reinstall | Smart (PATCH/MINOR in-place) | User-friendly |
| Version Tracking | Scattered files | Single source (version.json) | Clear history |
| Changelog | Manual | Auto-generated | Always up-to-date |
| Service Management | Manual scripts | WiX integration | Professional |
| Documentation | Basic | Comprehensive | Easy to follow |

---

## 🚀 Ready to Build!

```powershell
# 1. Initialize
cd TWeight.RS232Bridge
.\init-installer.ps1 -Install

# 2. First build
.\build-installer.ps1

# 3. Test
msiexec /i output\TWeightRS232Bridge-Setup-v1.0.0.msi /qn
Get-Service TWeightRS232Bridge

# 4. Verify web interface
Start-Process "http://localhost:5080"

# ✨ Done! Installer is ready for distribution
```

---

**Last Updated**: 31 Jan 2026, 12:00 UTC+7  
**Status**: Ready for implementation 🎉

For questions or issues, refer to:
- **Detailed Plan**: [WINDOWS_SERVICE_MSI_PLAN.md](WINDOWS_SERVICE_MSI_PLAN.md)
- **Quick Start**: [QUICK_START.md](QUICK_START.md)
