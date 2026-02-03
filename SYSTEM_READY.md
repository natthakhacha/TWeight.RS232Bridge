# TWeight RS232 Bridge - MSI Build System READY ✅

**Status:** MSI build system infrastructure complete and ready to build

**Date:** January 31, 2026

**Next Action Required:** Install WiX Toolset v4, then run build-installer.ps1

---

## 📊 System Infrastructure Summary

### ✅ Completed Components

#### 1. **Semantic Versioning System**
- **File:** [scripts/version.ps1](scripts/version.ps1) (12 KB)
- **Functions:**
  - Auto-increment PATCH version on every build
  - Support manual MINOR/MAJOR version bumps
  - Update .csproj files automatically
  - Generate CHANGELOG.md entries from git commits
  - Track build history in version.json
  - Auto-extract git commit hash and release date

#### 2. **Build Orchestration**
- **File:** [build-installer.ps1](build-installer.ps1) (14 KB)
- **Features:**
  - 8-step automated build pipeline
  - Auto PATCH increment in Step 0
  - .NET 10.0 application publish (self-contained, win-x64)
  - WiX heat.exe component generation
  - WiX candle.exe compilation
  - WiX light.exe MSI linking
  - Build report generation
  - Optional code signing support

#### 3. **MSI Installer Definition**
- **Files:**
  - [installer/Product.wxs](installer/Product.wxs) (12 KB) - Main product definition
  - [installer/UI.wxs](installer/UI.wxs) (3.5 KB) - User interface dialogs

- **Features:**
  - Windows Service registration (LocalSystem, auto-start)
  - Service lifecycle management (stop/start/restart)
  - In-place upgrade for PATCH/MINOR versions
  - Full reinstall for MAJOR versions
  - Downgrade prevention
  - Automatic SSL certificate generation
  - Windows Firewall rules (ports 5080 HTTP, 5443 HTTPS)
  - URL ACL configuration for HTTP listener
  - Custom actions for service management

#### 4. **Environment Initialization**
- **File:** [init-installer.ps1](init-installer.ps1) (5.8 KB)
- **Functions:**
  - Checks prerequisites (PowerShell 7, .NET SDK, WiX, Git)
  - Creates directory structure (output, publish, public folders)
  - Initializes Git repository
  - Prepares for NuGet package restore
  - Displays next steps after completion

#### 5. **WiX Toolset Installer**
- **File:** [install-wix.ps1](install-wix.ps1) (9.7 KB)
- **Functions:**
  - Automated WiX Toolset v4 installation
  - Downloads from GitHub releases
  - Adds to system PATH
  - Verifies installation
  - Requires Administrator privileges

#### 6. **Version Tracking**
- **File:** [version.json](version.json) (596 bytes)
- **Structure:**
  ```json
  {
    "version": "1.0.0",
    "build": 1,
    "releaseDate": "2026-01-31",
    "gitHash": "HEAD",
    "framework": ".NET 10.0",
    "changeLog": { "1.0.0": "Initial release" },
    "buildHistory": [...]
  }
  ```

---

## 📚 Documentation Created

| File | Size | Purpose |
|------|------|---------|
| [WINDOWS_SERVICE_MSI_PLAN.md](WINDOWS_SERVICE_MSI_PLAN.md) | 44 KB | Complete 5-phase implementation guide (1,259 lines) |
| [BUILD_INSTRUCTIONS.md](BUILD_INSTRUCTIONS.md) | 6.1 KB | Quick start and build commands reference |
| [QUICK_START.md](QUICK_START.md) | 9.3 KB | Usage examples and troubleshooting |
| [SETUP_REQUIREMENTS.md](SETUP_REQUIREMENTS.md) | 4.3 KB | System requirements and prerequisites |
| [UPDATE.md](UPDATE.md) | 9.8 KB | Summary of implemented features |

---

## 🔧 Current System Status

### Environment Check Results

```
✅ PowerShell 7+ installed
   Location: C:\Program Files\PowerShell\7\pwsh.exe
   
✅ .NET SDK installed  
   Version: 10.0.102
   Location: C:\Program Files\dotnet\
   
✅ Git installed
   Version: 2.44.0.windows.1
   
❌ WiX Toolset v4 NOT installed
   REQUIRED for: MSI compilation
   Download: https://github.com/wixtoolset/wix4/releases
```

### Project Structure

```
TWeight.RS232Bridge/
├── 📄 Scripts for building
│   ├── build-installer.ps1 ............... Main build orchestrator
│   ├── init-installer.ps1 ............... Environment setup
│   ├── install-wix.ps1 .................. WiX installer
│   └── scripts/
│       └── version.ps1 .................. Version management
│
├── 📦 WiX Installer Definition
│   └── installer/
│       ├── Product.wxs .................. MSI definition
│       └── UI.wxs ....................... UI dialogs
│
├── 🔍 Version Control
│   └── version.json ..................... Version tracking
│
├── 📚 Documentation
│   ├── WINDOWS_SERVICE_MSI_PLAN.md ...... Full implementation guide
│   ├── BUILD_INSTRUCTIONS.md ........... Quick start guide  
│   ├── QUICK_START.md .................. Usage examples
│   ├── SETUP_REQUIREMENTS.md ........... System requirements
│   └── UPDATE.md ....................... Feature summary
│
└── 📁 Build Output (created during build)
    ├── output/ .......................... MSI files
    └── publish/ ......................... Published app
```

---

## 🚀 Getting Started (3 Steps)

### Step 1: Install WiX Toolset v4 (10-15 minutes)

**Option A: Manual Download**
1. Go to: https://github.com/wixtoolset/wix4/releases
2. Download latest: `wix-VERSION-x64.exe` (~100 MB)
3. Run installer as Administrator
4. Restart PowerShell

**Option B: Automatic (requires PowerShell as Administrator)**
```powershell
cd "C:\Users\KHACHA\source\repos\natthakhacha\Tweightv3\TWeight.RS232Bridge"
pwsh -ExecutionPolicy Bypass -File install-wix.ps1
```

**Verify Installation:**
```powershell
Get-Command heat.exe, candle.exe, light.exe
```

### Step 2: Initialize Environment

```powershell
cd "C:\Users\KHACHA\source\repos\natthakhacha\Tweightv3\TWeight.RS232Bridge"
pwsh -ExecutionPolicy Bypass -File init-installer.ps1 -Install
```

### Step 3: Build MSI Installer

```powershell
pwsh -ExecutionPolicy Bypass -File build-installer.ps1
```

**Output:**
- `output\TWeightRS232Bridge-Setup-v1.0.0.msi` (≈80-100 MB)
- `output\build-report.txt` (build details)
- `version.json` (updated to v1.0.1)

---

## 📋 Version Bumping Strategy

### Automatic PATCH Increment (Default)
Every build increments PATCH version automatically:
```
v1.0.0 → v1.0.1 → v1.0.2 → v1.0.3 ...
```

**Build Command:**
```powershell
.\build-installer.ps1
```

**Result:**
- Creates MSI: `TWeightRS232Bridge-Setup-v1.0.X.msi`
- Installs as in-place upgrade on target system
- Service stops → installs → service starts

### Manual MINOR Version Bump
For new features:
```powershell
.\build-installer.ps1 -Minor
```

**Versions:**
- v1.0.X → v1.1.0 (new features)
- Creates MSI: `TWeightRS232Bridge-Setup-v1.1.0.msi`

### Manual MAJOR Version Bump
For breaking changes:
```powershell
.\build-installer.ps1 -Major
```

**Versions:**
- v1.X.X → v2.0.0 (breaking changes)
- Triggers full reinstall on target system
- Creates MSI: `TWeightRS232Bridge-Setup-v2.0.0.msi`

### With Changelog Entry
```powershell
.\build-installer.ps1 -Message "Added serial port detection features"
```

Result: Adds entry to version.json changeLog and CHANGELOG.md

---

## 🧪 Testing the MSI

### Install on Current Machine
```powershell
msiexec /i output\TWeightRS232Bridge-Setup-v1.0.0.msi /l*v install.log
```

### Check Service Status
```powershell
Get-Service TWeightRS232Bridge
```

### View Service Logs
```powershell
Get-Content "C:\Program Files\TWeight\RS232Bridge\logs\bridge-*.log" -Tail 50
```

### Test Upgrade Path
```powershell
# Build and install v1.0.1
.\build-installer.ps1
msiexec /i output\TWeightRS232Bridge-Setup-v1.0.1.msi /l*v install-v101.log

# Build and install v1.1.0 (new features)
.\build-installer.ps1 -Minor
msiexec /i output\TWeightRS232Bridge-Setup-v1.1.0.msi /l*v install-v110.log
```

---

## 📊 Build Output Details

When you run `build-installer.ps1`, here's what happens:

```
🔨 Building TWeight RS232 Bridge Installer
━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━

Step 0: Update Version
   ✅ Increment PATCH: 1.0.0 → 1.0.1
   ✅ Update version.json
   ✅ Update .csproj files
   ✅ Generate CHANGELOG entry

Step 1: Clean Build Artifacts
   ✅ Remove old publish files
   ✅ Create fresh output directory

Step 2: Publish .NET Application  
   ✅ Publish TWeight.RS232Bridge.Service
   ✅ Self-contained runtime (win-x64)
   ✅ Output: publish\TWeight.RS232Bridge.Service
   📦 Size: 85-90 MB (includes .NET 10.0 runtime)

Step 3: Copy Additional Files
   ✅ Copy wwwroot files
   ✅ Copy configuration files
   ✅ Copy public assets

Step 4: Generate WiX Components (heat.exe)
   ✅ Scan published files
   ✅ Generate: installer\GeneratedComponents.wxs
   ✅ File count: ~500 files

Step 5: Compile WiX (candle.exe)
   ✅ Compile: installer\Product.wxs
   ✅ Compile: installer\UI.wxs
   ✅ Compile: installer\GeneratedComponents.wxs
   ✅ Generate object files (.wixobj)

Step 6: Link MSI (light.exe)
   ✅ Link WiX object files
   ✅ Create: output\TWeightRS232Bridge-Setup-v1.0.1.msi
   ✅ MSI size: 80-100 MB

Step 7: Generate Build Report
   ✅ Report: output\build-report.txt
   ✅ Lists all created files and sizes
   ✅ Build success confirmation

━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━
✨ Build Complete!
📦 MSI Location: output\TWeightRS232Bridge-Setup-v1.0.1.msi
📊 Build Report: output\build-report.txt
```

---

## 🎯 Next Phases After Build

### Phase 4: Testing (1-2 weeks)
- [ ] Test MSI on Windows 10 (clean VM)
- [ ] Test MSI on Windows 11 (clean VM)  
- [ ] Test MSI on Windows Server 2022
- [ ] Test install → update → uninstall workflows
- [ ] Test downgrade prevention
- [ ] Verify firewall configuration
- [ ] Verify SSL certificate generation
- [ ] Verify service auto-start on reboot

### Phase 5: Production Release (1 week)
- [ ] Sign MSI with code signing certificate (optional)
- [ ] Create GitHub release tags
- [ ] Upload MSI files to GitHub Releases
- [ ] Update README with download links
- [ ] Create release notes
- [ ] Monitor for error reports

---

## 📖 Key Documentation

For detailed information, see:

1. **Complete Implementation Plan**
   - File: [WINDOWS_SERVICE_MSI_PLAN.md](WINDOWS_SERVICE_MSI_PLAN.md)
   - Content: 5-phase implementation with architecture, design decisions, troubleshooting

2. **Build Command Reference**
   - File: [BUILD_INSTRUCTIONS.md](BUILD_INSTRUCTIONS.md)
   - Content: Quick start, version bumping, testing procedures

3. **Usage Examples**
   - File: [QUICK_START.md](QUICK_START.md)
   - Content: Common build scenarios, troubleshooting tips

4. **System Requirements**
   - File: [SETUP_REQUIREMENTS.md](SETUP_REQUIREMENTS.md)
   - Content: Prerequisites, installation methods, verification

---

## ⚡ Quick Reference Commands

```powershell
# Navigate to project
cd C:\Users\KHACHA\source\repos\natthakhacha\Tweightv3\TWeight.RS232Bridge

# Initialize (first time only)
pwsh -ExecutionPolicy Bypass -File init-installer.ps1 -Install

# Standard build (auto PATCH increment)
pwsh -ExecutionPolicy Bypass -File build-installer.ps1

# Build with MINOR version bump
pwsh -ExecutionPolicy Bypass -File build-installer.ps1 -Minor

# Build with MAJOR version bump
pwsh -ExecutionPolicy Bypass -File build-installer.ps1 -Major

# Clean and rebuild
pwsh -ExecutionPolicy Bypass -File build-installer.ps1 -Clean

# Check service status
Get-Service TWeightRS232Bridge

# View service logs
Get-Content "C:\Program Files\TWeight\RS232Bridge\logs\bridge-*.log" -Tail 50

# Install MSI (test)
msiexec /i output\TWeightRS232Bridge-Setup-v1.0.0.msi /l*v install.log

# Uninstall service
msiexec /x output\TWeightRS232Bridge-Setup-v1.0.0.msi
```

---

## ✅ Verification Checklist

Before building, verify:

- [x] All build scripts created and executable
- [x] WiX installer definition (Product.wxs, UI.wxs) created
- [x] Version tracking system (version.json) initialized
- [x] .csproj files configured for self-contained deployment
- [x] Documentation complete and accurate
- [x] Git repository initialized
- [ ] ⏳ **WiX Toolset v4 installed** ← ACTION REQUIRED

## 🎉 Success Indicators

You'll know the system is working when:

✅ `build-installer.ps1` completes without errors
✅ MSI file created: `output\TWeightRS232Bridge-Setup-v1.0.X.msi` (>80 MB)
✅ `build-report.txt` generated with build statistics
✅ MSI can be installed on test machine
✅ Windows Service "TWeight RS232 Bridge" appears in Services.msc
✅ Service starts automatically and logs appear in `C:\Program Files\TWeight\RS232Bridge\logs\`

---

## 🆘 Support & Troubleshooting

### Common Issues

**"WiX tools not found"**
- Restart PowerShell (required after WiX installation)
- Or restart entire computer
- Verify WiX installed at: `C:\Program Files (x86)\WiX Toolset v4.0\`

**Build fails: "heat.exe not found"**
- Run PowerShell as Administrator
- Verify WiX installation: `Get-Command heat.exe`
- Manually add to PATH if needed

**Port 5080/5443 in use**
- Stop other applications using these ports
- Or modify firewall rules in `installer\Product.wxs`

**"Cannot find .csproj file"**
- Project files should be at:
  - `src\TWeight.RS232Bridge.Service\TWeight.RS232Bridge.Service.csproj`
  - `src\TWeight.RS232Bridge.Core\TWeight.RS232Bridge.Core.csproj`

See [QUICK_START.md](QUICK_START.md) for more troubleshooting tips.

---

## 🎯 Action Required NOW

### IMPORTANT: Install WiX Toolset v4

The build system is complete and ready, but requires WiX Toolset v4 to compile the MSI.

**Choose one installation method:**

1. **Fastest:** Manual download
   - Download: https://github.com/wixtoolset/wix4/releases
   - Run installer as Administrator
   - Restart PowerShell

2. **Automatic:** Run as Administrator
   ```powershell
   cd "C:\Users\KHACHA\source\repos\natthakhacha\Tweightv3\TWeight.RS232Bridge"
   pwsh -ExecutionPolicy Bypass -File install-wix.ps1
   ```

3. **Via Chocolatey:**
   ```powershell
   choco install wixtoolset -y
   ```

### Then Build the MSI

```powershell
cd "C:\Users\KHACHA\source\repos\natthakhacha\Tweightv3\TWeight.RS232Bridge"
pwsh -ExecutionPolicy Bypass -File build-installer.ps1
```

---

**System Status:** ✅ READY TO BUILD (pending WiX installation)

**Last Updated:** January 31, 2026
