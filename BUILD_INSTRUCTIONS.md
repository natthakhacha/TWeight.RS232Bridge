# 🚀 READY TO BUILD MSI - Installation Instructions

## Current Status

✅ **Environment Ready:**
- PowerShell 7.4+ installed
- .NET 10.0 SDK installed  
- Git 2.44.0 installed
- Build scripts created and verified
- WiX installer definition files created

❌ **Missing Component:**
- **WiX Toolset v4** (Required for MSI compilation)

## Quick Setup (3 Steps)

### Step 1: Install WiX Toolset v4
**Required to build the MSI installer**

#### Option A: Direct Download (Fastest)
1. **Download:**
   - Go to: https://github.com/wixtoolset/wix4/releases
   - Find the latest release (v4.0.x or higher)
   - Download: `wix-VERSION-x64.exe` (approximately 100 MB)

2. **Install:**
   - Run the downloaded `.exe` file as Administrator
   - Click through the installer with default settings
   - Installation takes 2-5 minutes
   - **IMPORTANT:** Restart PowerShell after installation

#### Option B: Chocolatey (if installed)
```powershell
choco install wixtoolset -y
```
Then restart PowerShell.

#### Option C: Automatic Installation
Run as Administrator in PowerShell:
```powershell
cd "C:\Users\KHACHA\source\repos\natthakhacha\Tweightv3\TWeight.RS232Bridge"
pwsh -ExecutionPolicy Bypass -File install-wix.ps1
```
*Note: This requires PowerShell running as Administrator*

### Step 2: Verify WiX Installation
After installing, verify in a **new PowerShell window**:

```powershell
Get-Command heat.exe, candle.exe, light.exe
```

Expected output:
```
Name     CommandType  Path
----     -----------  ----
heat.exe ExternalScript C:\Program Files (x86)\WiX Toolset v4.0\bin\heat.exe
candle.exe ExternalScript C:\Program Files (x86)\WiX Toolset v4.0\bin\candle.exe
light.exe ExternalScript C:\Program Files (x86)\WiX Toolset v4.0\bin\light.exe
```

### Step 3: Build the MSI

In PowerShell, navigate to the project directory and build:

```powershell
cd "C:\Users\KHACHA\source\repos\natthakhacha\Tweightv3\TWeight.RS232Bridge"

# Initialize environment (first time only)
pwsh -ExecutionPolicy Bypass -File init-installer.ps1 -Install

# Build the MSI with auto PATCH version increment
pwsh -ExecutionPolicy Bypass -File build-installer.ps1
```

The MSI installer will be created in:
```
output\TWeightRS232Bridge-Setup-v1.0.0.msi
```

## Build Commands Reference

### Standard Build (auto PATCH increment to v1.0.1, v1.0.2, etc.)
```powershell
.\build-installer.ps1
```

### Build with MINOR version bump (v1.1.0)
```powershell
.\build-installer.ps1 -Minor
```

### Build with MAJOR version bump (v2.0.0)
```powershell
.\build-installer.ps1 -Major
```

### Build with custom message for changelog
```powershell
.\build-installer.ps1 -Message "Added new serial port detection features"
```

### Clean and rebuild everything
```powershell
.\build-installer.ps1 -Clean
```

## What Gets Built

Once you run `build-installer.ps1`, it will:

1. **Update Version** (v1.0.0 automatically incremented to v1.0.1 on next build)
2. **Publish .NET Application** (self-contained, win-x64 architecture)
3. **Generate WiX Components** (heat.exe scans published files)
4. **Compile WiX** (candle.exe creates object files)
5. **Link MSI** (light.exe creates final installer)
6. **Generate Report** (shows file sizes and build status)

Output files:
- `output\TWeightRS232Bridge-Setup-v1.0.0.msi` - The installer
- `output\build-report.txt` - Build details and file information
- `version.json` - Updated version tracking file

## Testing the MSI

After building, test the installer:

```powershell
# Test on current machine (requires admin)
msiexec /i output\TWeightRS232Bridge-Setup-v1.0.0.msi /l*v install.log

# Or use GUI installer
output\TWeightRS232Bridge-Setup-v1.0.0.msi
```

Check service:
```powershell
Get-Service TWeightRS232Bridge
```

View service logs:
```powershell
Get-Content "C:\Program Files\TWeight\RS232Bridge\logs\bridge-*.log" -Tail 50
```

## Documentation

- **Plan:** [WINDOWS_SERVICE_MSI_PLAN.md](WINDOWS_SERVICE_MSI_PLAN.md) - Complete implementation guide
- **Quick Start:** [QUICK_START.md](QUICK_START.md) - Usage examples and scenarios
- **Setup Guide:** [SETUP_REQUIREMENTS.md](SETUP_REQUIREMENTS.md) - Detailed requirements
- **Update Summary:** [UPDATE.md](UPDATE.md) - What was implemented

## Next Steps After Building

1. ✅ Install WiX Toolset v4
2. ✅ Run first MSI build
3. ⏳ Test on Windows 10, 11, and Server 2022 VMs
4. ⏳ Test upgrade paths (v1.0.0 → v1.0.1 → v1.1.0)
5. ⏳ Test downgrade prevention
6. ⏳ Package for production release

## Troubleshooting

### "WiX tools not found" after installation
- Restart PowerShell (required for PATH to update)
- Restart the entire computer if it still doesn't work
- Verify WiX installed at: `C:\Program Files (x86)\WiX Toolset v4.0\bin\`

### Build fails with "heat.exe not found"
1. Verify WiX is installed: `dir "C:\Program Files (x86)\WiX Toolset v4.0"`
2. Restart PowerShell
3. Manually add WiX to PATH in PowerShell as Administrator:
   ```powershell
   $env:Path = "C:\Program Files (x86)\WiX Toolset v4.0\bin;$env:Path"
   ```

### .NET build fails
- Ensure .NET SDK is installed: `dotnet --version` (should show 9.0 or higher)
- Clean and rebuild: `.\build-installer.ps1 -Clean`

### Port 5080/5443 already in use
- Service configures these ports during installation
- If ports are in use, you may need to:
  - Close other applications using these ports
  - Or modify the firewall rules in `installer\Product.wxs`

## Success Confirmation

You'll know everything is working when:

✅ PowerShell shows no errors during build
✅ `output\TWeightRS232Bridge-Setup-v1.0.0.msi` file is created
✅ File size is > 80 MB (includes .NET runtime)
✅ Running the MSI installs the Windows Service
✅ Service appears in Services.msc as "TWeight RS232 Bridge"
✅ Service starts automatically on system boot

---

**Ready to install WiX Toolset v4 and build?**

Download WiX from: https://github.com/wixtoolset/wix4/releases

Then come back and run:
```powershell
pwsh -ExecutionPolicy Bypass -File build-installer.ps1
```
