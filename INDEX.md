# 📑 TWeight RS232 Bridge - MSI Build System Index

## 🎯 Start Here

**New to this system?** Read these files in order:

1. **[BUILD_INSTRUCTIONS.md](BUILD_INSTRUCTIONS.md)** (6 min read)
   - Quick 3-step setup
   - Install WiX → Initialize → Build
   - Common commands reference

2. **[MSI_READY_REPORT.md](MSI_READY_REPORT.md)** (10 min read)
   - Complete deployment summary
   - What was built and why
   - System status overview

3. **[WINDOWS_SERVICE_MSI_PLAN.md](WINDOWS_SERVICE_MSI_PLAN.md)** (Reference)
   - Complete implementation guide (1,259 lines)
   - All technical details and architecture
   - Phase 1-5 breakdown

---

## 📚 Documentation by Purpose

### 🚀 Getting Started
- **[BUILD_INSTRUCTIONS.md](BUILD_INSTRUCTIONS.md)** - Quick start guide
- **[QUICK_START.md](QUICK_START.md)** - Usage examples and scenarios
- **[SETUP_REQUIREMENTS.md](SETUP_REQUIREMENTS.md)** - System requirements

### 📖 Complete Reference
- **[WINDOWS_SERVICE_MSI_PLAN.md](WINDOWS_SERVICE_MSI_PLAN.md)** - Master guide (1,259 lines)
- **[MSI_READY_REPORT.md](MSI_READY_REPORT.md)** - Deployment summary
- **[SYSTEM_READY.md](SYSTEM_READY.md)** - System status report
- **[UPDATE.md](UPDATE.md)** - Features summary

### 🔧 Building & Versioning
- **[build-installer.ps1](build-installer.ps1)** - Main build script (387 lines)
- **[scripts/version.ps1](scripts/version.ps1)** - Version management (338 lines)
- **[init-installer.ps1](init-installer.ps1)** - Environment setup (163 lines)
- **[install-wix.ps1](install-wix.ps1)** - WiX Toolset installer (315 lines)

### 📦 Configuration
- **[installer/Product.wxs](installer/Product.wxs)** - MSI product definition
- **[installer/UI.wxs](installer/UI.wxs)** - Installation UI dialogs
- **[version.json](version.json)** - Version tracking

---

## 🎯 Quick Decision Tree

### "I want to..."

**...build the first MSI**
1. Read: [BUILD_INSTRUCTIONS.md](BUILD_INSTRUCTIONS.md)
2. Run: Install WiX Toolset v4
3. Run: `pwsh -ExecutionPolicy Bypass -File build-installer.ps1`

**...understand how versioning works**
1. Read: [QUICK_START.md](QUICK_START.md) - "Version Bumping Strategy"
2. Review: [scripts/version.ps1](scripts/version.ps1)
3. Check: [version.json](version.json)

**...see how the build pipeline works**
1. Read: [WINDOWS_SERVICE_MSI_PLAN.md](WINDOWS_SERVICE_MSI_PLAN.md) - "Architecture Section"
2. Review: [build-installer.ps1](build-installer.ps1) - Overview comments
3. Check: Output files created during build

**...understand the MSI configuration**
1. Review: [installer/Product.wxs](installer/Product.wxs) - Comments explain each section
2. Read: [WINDOWS_SERVICE_MSI_PLAN.md](WINDOWS_SERVICE_MSI_PLAN.md) - "MSI Definition" section
3. Check: [installer/UI.wxs](installer/UI.wxs) - UI configuration

**...troubleshoot a build error**
1. Read: [QUICK_START.md](QUICK_START.md) - "Troubleshooting" section
2. Check: `output/build-report.txt` - Build error details
3. Review: [SETUP_REQUIREMENTS.md](SETUP_REQUIREMENTS.md) - "Troubleshooting" section

**...learn about testing procedures**
1. Read: [BUILD_INSTRUCTIONS.md](BUILD_INSTRUCTIONS.md) - "Testing the MSI" section
2. Read: [WINDOWS_SERVICE_MSI_PLAN.md](WINDOWS_SERVICE_MSI_PLAN.md) - "Phase 4: Testing" section
3. Follow test commands provided

**...understand the complete system**
1. Start with: [BUILD_INSTRUCTIONS.md](BUILD_INSTRUCTIONS.md) (6 KB, 10 min)
2. Then read: [WINDOWS_SERVICE_MSI_PLAN.md](WINDOWS_SERVICE_MSI_PLAN.md) (44 KB, 30 min)
3. Review: [MSI_READY_REPORT.md](MSI_READY_REPORT.md) (20 KB, 15 min)
4. Reference: [QUICK_START.md](QUICK_START.md) (9 KB, 5 min)

---

## 🗂️ File Directory

```
TWeight.RS232Bridge/

📄 Documentation
├─ INDEX.md (this file) ..................... Navigation guide
├─ BUILD_INSTRUCTIONS.md (6.1 KB) ......... Quick start
├─ MSI_READY_REPORT.md (20+ KB) .......... Deployment summary
├─ SYSTEM_READY.md (15+ KB) .............. System status
├─ WINDOWS_SERVICE_MSI_PLAN.md (44 KB) .. Complete guide
├─ QUICK_START.md (9.3 KB) .............. Usage examples
├─ SETUP_REQUIREMENTS.md (4.3 KB) ....... Requirements
└─ UPDATE.md (9.8 KB) .................. Features summary

🔨 Build Scripts
├─ build-installer.ps1 (14 KB) ......... Main orchestrator
├─ init-installer.ps1 (5.8 KB) ........ Environment setup
├─ install-wix.ps1 (9.7 KB) .......... WiX installer
└─ scripts/
   └─ version.ps1 (12 KB) ........... Version management

📦 MSI Definition
└─ installer/
   ├─ Product.wxs (12 KB) .......... MSI configuration
   └─ UI.wxs (3.5 KB) ............ UI dialogs

🔧 Configuration
└─ version.json (596 B) ........... Version tracking
```

---

## 📊 Documentation Statistics

| File | Size | Lines | Read Time |
|------|------|-------|-----------|
| INDEX.md (this file) | - | - | 5 min |
| BUILD_INSTRUCTIONS.md | 6.1 KB | 200 | 5 min |
| MSI_READY_REPORT.md | 20 KB | 500 | 10 min |
| SYSTEM_READY.md | 15 KB | 400 | 10 min |
| WINDOWS_SERVICE_MSI_PLAN.md | 44 KB | 1,259 | 30 min |
| QUICK_START.md | 9.3 KB | 280 | 5 min |
| SETUP_REQUIREMENTS.md | 4.3 KB | 150 | 3 min |
| UPDATE.md | 9.8 KB | 280 | 5 min |
| **TOTAL DOCS** | **108 KB** | **~3,400** | **~70 min** |

---

## ✅ Checklist Before Building

Before running `build-installer.ps1`, verify:

- [ ] PowerShell 7+ installed: `$PSVersionTable.PSVersion`
- [ ] .NET SDK installed: `dotnet --version`
- [ ] Git installed: `git --version`
- [ ] WiX Toolset v4 installed: `Get-Command heat.exe, candle.exe, light.exe`
- [ ] Correct directory: `C:\Users\KHACHA\source\repos\natthakhacha\Tweightv3\TWeight.RS232Bridge`
- [ ] All files present: `ls *.ps1 *.md installer/`

---

## 🚀 Common Commands

```powershell
# Navigate to project
cd "C:\Users\KHACHA\source\repos\natthakhacha\Tweightv3\TWeight.RS232Bridge"

# Install WiX (first time)
pwsh -ExecutionPolicy Bypass -File install-wix.ps1

# Initialize environment (first time)
pwsh -ExecutionPolicy Bypass -File init-installer.ps1 -Install

# Build MSI (auto PATCH increment)
pwsh -ExecutionPolicy Bypass -File build-installer.ps1

# Build with version flags
pwsh -ExecutionPolicy Bypass -File build-installer.ps1 -Minor  # v1.1.0
pwsh -ExecutionPolicy Bypass -File build-installer.ps1 -Major  # v2.0.0

# Clean and rebuild
pwsh -ExecutionPolicy Bypass -File build-installer.ps1 -Clean

# Check build report
cat output/build-report.txt

# Check service status
Get-Service TWeightRS232Bridge

# View logs
Get-Content "C:\Program Files\TWeight\RS232Bridge\logs\bridge-*.log" -Tail 50
```

---

## 🎓 Learning Path

### Level 1: Basic (5-10 minutes)
1. Read [BUILD_INSTRUCTIONS.md](BUILD_INSTRUCTIONS.md)
2. Run through 3-step quick start
3. Successfully build first MSI

### Level 2: Intermediate (20-30 minutes)
1. Review [QUICK_START.md](QUICK_START.md)
2. Study version bumping in [scripts/version.ps1](scripts/version.ps1)
3. Test different build scenarios (-Minor, -Major flags)
4. Understand [version.json](version.json) tracking

### Level 3: Advanced (60-90 minutes)
1. Read [WINDOWS_SERVICE_MSI_PLAN.md](WINDOWS_SERVICE_MSI_PLAN.md) - complete guide
2. Study [installer/Product.wxs](installer/Product.wxs) - WiX configuration
3. Understand [build-installer.ps1](build-installer.ps1) - 8-step pipeline
4. Review upgrade logic, service lifecycle, custom actions
5. Understand integration with Windows Service

### Level 4: Expert (2-3 hours)
1. Deep dive into [build-installer.ps1](build-installer.ps1) - write custom steps
2. Modify [installer/Product.wxs](installer/Product.wxs) - add features
3. Customize [scripts/version.ps1](scripts/version.ps1) - extend functionality
4. Implement CI/CD pipeline integration
5. Set up code signing and distribution

---

## 🆘 Getting Help

### For Common Issues
- Check: [QUICK_START.md](QUICK_START.md) - Troubleshooting section
- Check: [SETUP_REQUIREMENTS.md](SETUP_REQUIREMENTS.md) - Prerequisites section

### For Build Errors
- Look in: `output/build-report.txt` - Detailed build information
- Check: [BUILD_INSTRUCTIONS.md](BUILD_INSTRUCTIONS.md) - Common errors

### For Architecture Questions
- Read: [WINDOWS_SERVICE_MSI_PLAN.md](WINDOWS_SERVICE_MSI_PLAN.md) - Architecture section
- Review: Source code comments in [build-installer.ps1](build-installer.ps1)

### For Version Management
- Read: [QUICK_START.md](QUICK_START.md) - Version bumping section
- Study: [scripts/version.ps1](scripts/version.ps1) - Implementation details
- Check: [version.json](version.json) - Current version

---

## 📞 System Information

**Project:** TWeight RS232 Bridge MSI Installer  
**Framework:** .NET 10.0  
**Target OS:** Windows 10+ (64-bit)  
**Build System:** PowerShell 7+ / WiX Toolset v4  
**Version Tracking:** Semantic Versioning (MAJOR.MINOR.PATCH)  
**Location:** C:\Users\KHACHA\source\repos\natthakhacha\Tweightv3\TWeight.RS232Bridge

---

## 🎉 Ready to Build?

**Follow these 3 steps:**

1. **Install WiX Toolset v4**
   ```powershell
   pwsh -ExecutionPolicy Bypass -File install-wix.ps1
   # Restart PowerShell after installation
   ```

2. **Initialize Environment**
   ```powershell
   pwsh -ExecutionPolicy Bypass -File init-installer.ps1 -Install
   ```

3. **Build MSI**
   ```powershell
   pwsh -ExecutionPolicy Bypass -File build-installer.ps1
   ```

**Result:** MSI created at `output\TWeightRS232Bridge-Setup-v1.0.0.msi` (~90 MB)

---

**Last Updated:** January 31, 2026  
**Status:** Ready for MSI Building
