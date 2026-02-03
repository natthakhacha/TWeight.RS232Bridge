#!/usr/bin/env pwsh
<#
.SYNOPSIS
    TWeight RS232 Bridge Version Management Script
    
.DESCRIPTION
    Manages semantic versioning for the project. Auto-increments version,
    updates all version files, and maintains changelog.
    
.PARAMETER Version
    Explicit version to set (format: X.Y.Z)
    
.PARAMETER Major
    Increment MAJOR version (X.y.z -> (X+1).0.0)
    
.PARAMETER Minor
    Increment MINOR version (x.Y.z -> x.(Y+1).0)
    
.PARAMETER Patch
    Increment PATCH version (x.y.Z -> x.y.(Z+1)) [DEFAULT]
    
.PARAMETER NoVersionBump
    Don't increment version, just update build number
    
.PARAMETER UpdateChangelog
    Add entry to CHANGELOG.md with git log since last tag
    
.EXAMPLE
    ./version.ps1                           # Auto-increment PATCH
    ./version.ps1 -Minor                    # Increment MINOR
    ./version.ps1 -Version "1.2.0"          # Set explicit version
    ./version.ps1 -NoVersionBump            # Keep version, update build
#>

param(
    [string]$Version,
    [switch]$Major,
    [switch]$Minor,
    [switch]$Patch,
    [switch]$NoVersionBump,
    [switch]$UpdateChangelog,
    [string]$Message
)

$ErrorActionPreference = "Stop"
$root = (Split-Path -Parent $MyInvocation.MyCommand.Path) | Split-Path -Parent
$versionFile = Join-Path $root "version.json"
$csprojFile = Join-Path $root "src\TWeight.RS232Bridge.Service\TWeight.RS232Bridge.Service.csproj"
$changelogFile = Join-Path $root "CHANGELOG.md"

Write-Host "🔧 TWeight RS232 Bridge Version Management" -ForegroundColor Cyan
Write-Host "=" * 60

# ===============================================
# Function: Get current version
# ===============================================
function Get-CurrentVersion {
    if (Test-Path $versionFile) {
        $json = Get-Content $versionFile | ConvertFrom-Json
        return [PSCustomObject]@{
            Version = $json.version
            Build = $json.build
            ReleaseDate = $json.releaseDate
            GitHash = $json.gitHash
        }
    }
    else {
        # Default initial version
        return [PSCustomObject]@{
            Version = "1.0.0"
            Build = 0
            ReleaseDate = (Get-Date -Format "yyyy-MM-dd")
            GitHash = (git rev-parse --short HEAD 2>$null) ?? "unknown"
        }
    }
}

# ===============================================
# Function: Parse version
# ===============================================
function Invoke-ParseVersion {
    param([string]$VersionString)
    
    if ($VersionString -match "^(\d+)\.(\d+)\.(\d+)$") {
        return [PSCustomObject]@{
            Major = [int]$matches[1]
            Minor = [int]$matches[2]
            Patch = [int]$matches[3]
        }
    }
    throw "Invalid version format: $VersionString (expected: X.Y.Z)"
}

# ===============================================
# Function: Increment version
# ===============================================
function Invoke-IncrementVersion {
    param(
        [PSCustomObject]$Current,
        [ValidateSet("Major", "Minor", "Patch")]
        [string]$Type = "Patch"
    )
    
    $parsed = Invoke-ParseVersion $Current.Version
    
    switch ($Type) {
        "Major" {
            $parsed.Major++
            $parsed.Minor = 0
            $parsed.Patch = 0
            Write-Host "📈 Incrementing MAJOR: $($Current.Version) → $($parsed.Major).$($parsed.Minor).$($parsed.Patch)" -ForegroundColor Yellow
        }
        "Minor" {
            $parsed.Minor++
            $parsed.Patch = 0
            Write-Host "📈 Incrementing MINOR: $($Current.Version) → $($parsed.Major).$($parsed.Minor).$($parsed.Patch)" -ForegroundColor Yellow
        }
        "Patch" {
            $parsed.Patch++
            Write-Host "📈 Incrementing PATCH: $($Current.Version) → $($parsed.Major).$($parsed.Minor).$($parsed.Patch)" -ForegroundColor Yellow
        }
    }
    
    return "$($parsed.Major).$($parsed.Minor).$($parsed.Patch)"
}

# ===============================================
# Function: Update version.json
# ===============================================
function Update-VersionJson {
    param(
        [string]$NewVersion,
        [int]$BuildNumber
    )
    
    $now = Get-Date -Format "yyyy-MM-dd"
    $gitHash = (git rev-parse --short HEAD 2>$null) ?? "unknown"
    
    $versionData = @{
        version = $NewVersion
        build = $BuildNumber
        releaseDate = $now
        gitHash = $gitHash
        changeLog = @{}
    }
    
    # Preserve existing changelog
    if (Test-Path $versionFile) {
        $existing = Get-Content $versionFile | ConvertFrom-Json
        if ($existing.PSObject.Properties["changeLog"]) {
            $versionData.changeLog = $existing.changeLog
        }
    }
    
    $versionData | ConvertTo-Json | Set-Content $versionFile
    Write-Host "✅ Updated version.json: $NewVersion (build #$BuildNumber)" -ForegroundColor Green
}

# ===============================================
# Function: Update .csproj
# ===============================================
function Update-CsProj {
    param([string]$NewVersion)
    
    if (-not (Test-Path $csprojFile)) {
        Write-Warning ".csproj not found: $csprojFile"
        return
    }
    
    $content = Get-Content $csprojFile -Raw
    
    # Update <Version>
    $content = $content -replace '<Version>[^<]+</Version>', "<Version>$NewVersion</Version>"
    
    # Update <AssemblyVersion>
    $content = $content -replace '<AssemblyVersion>[^<]+</AssemblyVersion>', "<AssemblyVersion>$NewVersion.0</AssemblyVersion>"
    
    # Update <FileVersion>
    $content = $content -replace '<FileVersion>[^<]+</FileVersion>', "<FileVersion>$NewVersion.0</FileVersion>"
    
    # Ensure properties exist (add if missing)
    if ($content -notmatch '<AssemblyVersion>') {
        $content = $content -replace '(<Version>[^<]+</Version>)', "`$1`n    <AssemblyVersion>$NewVersion.0</AssemblyVersion>"
    }
    if ($content -notmatch '<FileVersion>') {
        $content = $content -replace '(<Version>[^<]+</Version>)', "`$1`n    <FileVersion>$NewVersion.0</FileVersion>"
    }
    
    Set-Content $csprojFile $content
    Write-Host "✅ Updated .csproj: $NewVersion" -ForegroundColor Green
}

# ===============================================
# Function: Update CHANGELOG.md
# ===============================================
function Update-Changelog {
    param(
        [string]$NewVersion,
        [string]$Message
    )
    
    $date = Get-Date -Format "yyyy-MM-dd"
    $gitHash = (git rev-parse --short HEAD 2>$null) ?? "N/A"
    
    # Get commits since last tag
    $lastTag = (git describe --tags --abbrev=0 2>$null) ?? "HEAD"
    $commits = git log $lastTag..HEAD --oneline --no-decorate 2>$null
    
    $changelogEntry = @"
## [$NewVersion] - $date

**Git**: $gitHash

### Changes
"@
    
    if ($Message) {
        $changelogEntry += "`n- $Message`n"
    }
    
    if ($commits) {
        $commits | ForEach-Object {
            $changelogEntry += "`n- $_"
        }
    }
    else {
        $changelogEntry += "`n- Initial release"
    }
    
    # Update or create CHANGELOG.md
    if (Test-Path $changelogFile) {
        $existing = Get-Content $changelogFile -Raw
        # Insert after header
        $existing = $existing -replace '(# Changelog\s+\n)', "`$1$changelogEntry`n`n"
        Set-Content $changelogFile $existing
    }
    else {
        $header = @"
# Changelog

All notable changes to TWeight RS232 Bridge are documented here.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/).

$changelogEntry
"@
        Set-Content $changelogFile $header
    }
    
    Write-Host "✅ Updated CHANGELOG.md" -ForegroundColor Green
}

# ===============================================
# Function: Update version.json with changelog entry
# ===============================================
function Add-ChangelogEntry {
    param(
        [string]$Version,
        [string]$Message
    )
    
    $json = Get-Content $versionFile | ConvertFrom-Json
    $json.changeLog | Add-Member -NotePropertyName $Version -NotePropertyValue $Message -Force
    
    $json | ConvertTo-Json -Depth 10 | Set-Content $versionFile
}

# ===============================================
# Main Logic
# ===============================================

try {
    $current = Get-CurrentVersion
    Write-Host "📦 Current version: $($current.Version)" -ForegroundColor Gray
    Write-Host "   Build: $($current.Build)" -ForegroundColor Gray
    Write-Host "   Git: $($current.GitHash)" -ForegroundColor Gray
    
    # Determine new version
    $newVersion = $null
    $incrementType = "Patch"
    
    if ($Version) {
        # Explicit version provided
        Invoke-ParseVersion $Version | Out-Null  # Validate format
        $newVersion = $Version
        Write-Host "`n🎯 Setting explicit version: $newVersion" -ForegroundColor Cyan
    }
    elseif ($NoVersionBump) {
        # Keep current version, just increment build
        $newVersion = $current.Version
        Write-Host "`n⏸️  Keeping current version, incrementing build number" -ForegroundColor Yellow
    }
    else {
        # Auto-increment
        $incrementType = if ($Major) { "Major" } elseif ($Minor) { "Minor" } else { "Patch" }
        $newVersion = Invoke-IncrementVersion -Current $current -Type $incrementType
    }
    
    # Increment build number
    $newBuild = $current.Build + 1
    
    # Update files
    Update-VersionJson -NewVersion $newVersion -BuildNumber $newBuild
    Update-CsProj -NewVersion $newVersion
    
    if ($UpdateChangelog -or -not $NoVersionBump) {
        Update-Changelog -NewVersion $newVersion -Message $Message
    }
    
    if ($Message) {
        Add-ChangelogEntry -Version $newVersion -Message $Message
    }
    
    # Display summary
    Write-Host "`n" + ("=" * 60)
    Write-Host "✨ Version Update Summary" -ForegroundColor Green
    Write-Host "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    Write-Host "  Version:  $($current.Version) → $newVersion" -ForegroundColor Cyan
    Write-Host "  Build:    $($current.Build) → $newBuild" -ForegroundColor Cyan
    Write-Host "  Released: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')" -ForegroundColor Cyan
    Write-Host "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
    
    Write-Host "`n📝 Updated files:" -ForegroundColor Yellow
    Write-Host "  • $versionFile"
    Write-Host "  • $csprojFile"
    Write-Host "  • $changelogFile"
    
    Write-Host "`n💡 Next steps:" -ForegroundColor Cyan
    Write-Host "  1. Review changes: git diff"
    Write-Host "  2. Commit: git commit -am 'Bump version to $newVersion'"
    Write-Host "  3. Build MSI: .\build-installer.ps1"
    
    exit 0
}
catch {
    Write-Error "❌ Version update failed: $_"
    exit 1
}
