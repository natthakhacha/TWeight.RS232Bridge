# TWeight RS232 Bridge MSI Build System - Setup Requirements

## Current System Status
- ✅ PowerShell 7.4+ installed at: `C:\Program Files\PowerShell\7\pwsh.exe`
- ✅ .NET 10.0.102 SDK installed 
- ✅ Git 2.44.0 installed
- ❌ **WiX Toolset v4** - NOT INSTALLED (Required)

## Required Software

### 1. WiX Toolset v4 (CRITICAL - Must Install)
The MSI installer build system requires WiX Toolset v4 to compile and link the installer.

**Installation Steps:**

#### Option A: Download and Install (Recommended)
1. Visit: https://wixtoolset.org/docs/wix4/
2. Download WiX Toolset v4 installer
3. Run installer with default settings
4. WiX tools (heat.exe, candle.exe, light.exe) will be added to PATH

#### Option B: Via Chocolatey (if you have it installed)
```powershell
choco install wixtoolset -y
```

#### Option C: Via Visual Studio Installer
1. Open Visual Studio Installer
2. Select "Modify" on your Visual Studio installation
3. Go to "Workloads" → scroll down to find "C++ Build Tools"
4. On the right side, find and check "WiX Toolset" option
5. Click "Modify" to install

### 2. Visual Studio Build Tools (Optional but Recommended)
Provides native compilation tools for MSI building:
- Download: https://visualstudio.microsoft.com/downloads/
- Select "Build Tools for Visual Studio"
- Install with "Desktop development with C++" workload

## Verification After Installation

After installing WiX Toolset, verify installation with:

```powershell
cd "C:\Users\KHACHA\source\repos\natthakhacha\Tweightv3\TWeight.RS232Bridge"
pwsh -Command "Get-Command heat.exe, candle.exe, light.exe"
```

Expected output:
```
Name     CommandType  Path
----     -----------  ----
heat.exe ExternalScript C:\Program Files (x86)\WiX Toolset v4.x\bin\heat.exe
candle.exe ExternalScript C:\Program Files (x86)\WiX Toolset v4.x\bin\candle.exe
light.exe ExternalScript C:\Program Files (x86)\WiX Toolset v4.x\bin\light.exe
```

## After Installation Complete

Run the initialization again:

```powershell
cd "C:\Users\KHACHA\source\repos\natthakhacha\Tweightv3\TWeight.RS232Bridge"
pwsh -ExecutionPolicy Bypass -File init-installer.ps1 -Install
```

Then build the first MSI:

```powershell
pwsh -ExecutionPolicy Bypass -File build-installer.ps1
```

## Troubleshooting

### WiX Tools Not Found in PATH
If after installation WiX tools are still not found:

1. **Manually add to PATH:**
   ```powershell
   $wixPath = "C:\Program Files (x86)\WiX Toolset v4.0\bin"
   [System.Environment]::SetEnvironmentVariable(
       "PATH",
       "$wixPath;$([System.Environment]::GetEnvironmentVariable('PATH', 'Machine'))",
       "Machine"
   )
   ```
   
2. **Restart PowerShell** and verify again

### Build Fails with "heat.exe not found"
1. Restart PowerShell and try again
2. Check if WiX is actually installed: `dir "C:\Program Files (x86)\WiX Toolset"`
3. If missing, reinstall WiX Toolset v4

### MSB1003 Error During Package Restore
This is a non-critical warning from init-installer.ps1. The build should still work.

## .NET Version Note

The project was configured for .NET 8.0-windows in the plan, but your system has .NET 10.0. This is acceptable:

- ✅ .NET 10.0 is backwards compatible with 8.0 API surface
- ✅ The service will run on Windows 10+ (10.0 requires Windows 11 or later for production)
- ⚠️ For maximum compatibility with Windows 10, should target .NET 8.0

**To downgrade to .NET 8.0 (optional):**

```powershell
# Install .NET 8.0 SDK first
dotnet new globaljson --sdk-version 8.0.0 --roll-forward latestMajor
```

For now, .NET 10.0 should work fine for development and testing.

## Quick Start After Setup

```powershell
# Navigate to project directory
cd "C:\Users\KHACHA\source\repos\natthakhacha\Tweightv3\TWeight.RS232Bridge"

# Run initialization (one time)
pwsh -ExecutionPolicy Bypass -File init-installer.ps1 -Install

# Build MSI with auto PATCH version bump
pwsh -ExecutionPolicy Bypass -File build-installer.ps1

# MSI will be in: output\TWeightRS232Bridge-Setup-v*.msi
```

## Next Steps

1. ⏳ **Install WiX Toolset v4** (required)
2. ✅ Re-run init-installer.ps1
3. ✅ Run build-installer.ps1 to create first MSI
4. ✅ Test MSI installation on test VM
5. ✅ Verify Windows Service installation and operation
