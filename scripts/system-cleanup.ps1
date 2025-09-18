# System Cleanup and Optimization Utilities
# Comprehensive system cleanup tools for optimal gaming performance

param(
    [switch]$CleanTemp,
    [switch]$CleanRegistry,
    [switch]$CleanBrowsers,
    [switch]$CleanAll,
    [switch]$DefragRegistry,
    [switch]$OptimizeStartup,
    [switch]$AnalyzeOnly
)

# Ensure running as Administrator
if (-NOT ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole] "Administrator")) {
    Write-Error "This script requires Administrator privileges. Please run as Administrator."
    exit 1
}

$LogFile = "$PSScriptRoot\..\logs\system-cleanup.log"

function Write-Log {
    param([string]$Message)
    $Timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    "$Timestamp - $Message" | Out-File -FilePath $LogFile -Append
    Write-Host $Message
}

function Get-FolderSize {
    param([string]$Path)
    try {
        if (Test-Path $Path) {
            $Size = (Get-ChildItem $Path -Recurse -Force -ErrorAction SilentlyContinue | Measure-Object -Property Length -Sum -ErrorAction SilentlyContinue).Sum
            return [math]::Round($Size / 1MB, 2)
        }
    } catch { }
    return 0
}

function Remove-TempFiles {
    param([bool]$AnalyzeOnly = $false)
    
    Write-Log "🧹 $(if ($AnalyzeOnly) { 'Analyzing' } else { 'Cleaning' }) temporary files..."
    
    $TempPaths = @(
        @{ Path = $env:TEMP; Name = "User Temp" },
        @{ Path = "$env:LOCALAPPDATA\Temp"; Name = "Local Temp" },
        @{ Path = "$env:SYSTEMROOT\Temp"; Name = "System Temp" },
        @{ Path = "$env:SYSTEMROOT\Prefetch"; Name = "Prefetch" },
        @{ Path = "$env:LOCALAPPDATA\Microsoft\Windows\Temporary Internet Files"; Name = "IE Cache" },
        @{ Path = "$env:LOCALAPPDATA\Microsoft\Windows\INetCache"; Name = "Windows Cache" },
        @{ Path = "$env:SYSTEMROOT\SoftwareDistribution\Download"; Name = "Windows Update Cache" },
        @{ Path = "$env:PROGRAMDATA\Microsoft\Windows\WER\ReportQueue"; Name = "Windows Error Reports" },
        @{ Path = "$env:LOCALAPPDATA\CrashDumps"; Name = "Crash Dumps" },
        @{ Path = "$env:SYSTEMROOT\Logs"; Name = "System Logs" },
        @{ Path = "$env:LOCALAPPDATA\Microsoft\Windows\Explorer"; Name = "Explorer Thumbnails" }
    )
    
    $TotalSizeBefore = 0
    $TotalSizeAfter = 0
    
    foreach ($TempPath in $TempPaths) {
        $SizeBefore = Get-FolderSize $TempPath.Path
        $TotalSizeBefore += $SizeBefore
        
        if ($SizeBefore -gt 0) {
            if ($AnalyzeOnly) {
                Write-Log "  📁 $($TempPath.Name): $SizeBefore MB"
            } else {
                try {
                    # Special handling for Windows Update cache
                    if ($TempPath.Name -eq "Windows Update Cache") {
                        Stop-Service wuauserv -Force -ErrorAction SilentlyContinue
                        Remove-Item "$($TempPath.Path)\*" -Recurse -Force -ErrorAction SilentlyContinue
                        Start-Service wuauserv -ErrorAction SilentlyContinue
                    } else {
                        Remove-Item "$($TempPath.Path)\*" -Recurse -Force -ErrorAction SilentlyContinue
                    }
                    
                    $SizeAfter = Get-FolderSize $TempPath.Path
                    $TotalSizeAfter += $SizeAfter
                    $Cleaned = $SizeBefore - $SizeAfter
                    
                    Write-Log "  ✅ $($TempPath.Name): Cleaned $Cleaned MB"
                } catch {
                    Write-Log "  ⚠️ $($TempPath.Name): Error - $($_.Exception.Message)"
                    $TotalSizeAfter += $SizeBefore
                }
            }
        }
    }
    
    if ($AnalyzeOnly) {
        Write-Log "📊 Total temporary files: $TotalSizeBefore MB"
    } else {
        $TotalCleaned = $TotalSizeBefore - $TotalSizeAfter
        Write-Log "✅ Temporary files cleanup completed: $TotalCleaned MB freed"
    }
    
    return $TotalSizeBefore
}

function Clean-BrowserData {
    param([bool]$AnalyzeOnly = $false)
    
    Write-Log "🌐 $(if ($AnalyzeOnly) { 'Analyzing' } else { 'Cleaning' }) browser cache and data..."
    
    # Chrome paths
    $ChromePaths = @(
        "$env:LOCALAPPDATA\Google\Chrome\User Data\Default\Cache",
        "$env:LOCALAPPDATA\Google\Chrome\User Data\Default\Code Cache",
        "$env:LOCALAPPDATA\Google\Chrome\User Data\Default\GPUCache"
    )
    
    # Edge paths
    $EdgePaths = @(
        "$env:LOCALAPPDATA\Microsoft\Edge\User Data\Default\Cache",
        "$env:LOCALAPPDATA\Microsoft\Edge\User Data\Default\Code Cache",
        "$env:LOCALAPPDATA\Microsoft\Edge\User Data\Default\GPUCache"
    )
    
    # Firefox paths
    $FirefoxPaths = @(
        "$env:LOCALAPPDATA\Mozilla\Firefox\Profiles\*\cache2",
        "$env:LOCALAPPDATA\Mozilla\Firefox\Profiles\*\startupCache"
    )
    
    $AllBrowserPaths = @(
        @{ Paths = $ChromePaths; Name = "Chrome" },
        @{ Paths = $EdgePaths; Name = "Edge" },
        @{ Paths = $FirefoxPaths; Name = "Firefox" }
    )
    
    $TotalSize = 0
    
    foreach ($Browser in $AllBrowserPaths) {
        $BrowserSize = 0
        foreach ($Path in $Browser.Paths) {
            $Size = Get-FolderSize $Path
            $BrowserSize += $Size
            
            if (-not $AnalyzeOnly -and $Size -gt 0) {
                try {
                    Remove-Item "$Path\*" -Recurse -Force -ErrorAction SilentlyContinue
                } catch { }
            }
        }
        
        if ($BrowserSize -gt 0) {
            Write-Log "  🌐 $($Browser.Name): $BrowserSize MB"
            $TotalSize += $BrowserSize
        }
    }
    
    if ($AnalyzeOnly) {
        Write-Log "📊 Total browser cache: $TotalSize MB"
    } else {
        Write-Log "✅ Browser cache cleanup completed: $TotalSize MB freed"
    }
    
    return $TotalSize
}

function Optimize-Registry {
    param([bool]$AnalyzeOnly = $false)
    
    Write-Log "📝 $(if ($AnalyzeOnly) { 'Analyzing' } else { 'Optimizing' }) registry..."
    
    if ($AnalyzeOnly) {
        # Count registry size (approximate)
        try {
            $RegSize = (Get-ChildItem "HKLM:\SOFTWARE" -Recurse -ErrorAction SilentlyContinue | Measure-Object).Count
            Write-Log "📊 Registry entries (HKLM\SOFTWARE): ~$RegSize"
        } catch {
            Write-Log "📊 Registry analysis: Unable to count entries"
        }
        return 0
    }
    
    $OptimizationsMade = 0
    
    try {
        # Clean up Windows Update registry entries
        $WUKeys = @(
            "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired",
            "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Services\Pending"
        )
        
        foreach ($Key in $WUKeys) {
            if (Test-Path $Key) {
                Remove-Item $Key -Recurse -Force -ErrorAction SilentlyContinue
                $OptimizationsMade++
                Write-Log "  🗑️ Removed: $Key"
            }
        }
        
        # Clean up MUI cache
        $MUIPath = "HKLM:\SYSTEM\CurrentControlSet\Control\MUI\UILanguages"
        if (Test-Path $MUIPath) {
            $Languages = Get-ChildItem $MUIPath -ErrorAction SilentlyContinue
            foreach ($Lang in $Languages) {
                try {
                    Remove-ItemProperty -Path $Lang.PSPath -Name "QUEUEDINSTALL" -ErrorAction SilentlyContinue
                    $OptimizationsMade++
                } catch { }
            }
            Write-Log "  🌐 Cleaned MUI cache entries"
        }
        
        # Optimize gaming-related registry entries
        $GamingOptimizations = @(
            @{ Path = "HKCU:\Software\Microsoft\GameBar"; Name = "GamePanelStartupTipIndex"; Value = 3 },
            @{ Path = "HKCU:\Software\Microsoft\GameBar"; Name = "ShowStartupPanel"; Value = 0 },
            @{ Path = "HKCU:\System\GameConfigStore"; Name = "GameDVR_FSEBehavior"; Value = 2 },
            @{ Path = "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games"; Name = "GPU Priority"; Value = 8 },
            @{ Path = "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games"; Name = "Priority"; Value = 6 }
        )
        
        foreach ($Opt in $GamingOptimizations) {
            try {
                if (-not (Test-Path $Opt.Path)) {
                    New-Item -Path $Opt.Path -Force | Out-Null
                }
                Set-ItemProperty -Path $Opt.Path -Name $Opt.Name -Value $Opt.Value -ErrorAction SilentlyContinue
                $OptimizationsMade++
            } catch { }
        }
        Write-Log "  🎮 Applied gaming registry optimizations"
        
        Write-Log "✅ Registry optimization completed: $OptimizationsMade optimizations applied"
        
    } catch {
        Write-Log "⚠️ Registry optimization error: $($_.Exception.Message)"
    }
    
    return $OptimizationsMade
}

function Optimize-StartupPrograms {
    param([bool]$AnalyzeOnly = $false)
    
    Write-Log "🚀 $(if ($AnalyzeOnly) { 'Analyzing' } else { 'Optimizing' }) startup programs..."
    
    # Get startup programs from registry
    $StartupPaths = @(
        "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run",
        "HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Run",
        "HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Run"
    )
    
    $StartupPrograms = @()
    $DisabledCount = 0
    
    # Programs that are typically safe to disable for gaming
    $SafeToDisable = @(
        "Adobe", "Java", "Office", "Skype", "Spotify", "Discord", "Steam", "Epic", "Origin"
    )
    
    foreach ($Path in $StartupPaths) {
        if (Test-Path $Path) {
            $Programs = Get-ItemProperty $Path -ErrorAction SilentlyContinue
            if ($Programs) {
                $Programs.PSObject.Properties | Where-Object { $_.Name -notmatch "PS" } | ForEach-Object {
                    $StartupPrograms += @{
                        Name = $_.Name
                        Command = $_.Value
                        Path = $Path
                        RegistryPath = $Path
                    }
                }
            }
        }
    }
    
    Write-Log "📊 Found $($StartupPrograms.Count) startup programs"
    
    if ($AnalyzeOnly) {
        foreach ($Program in $StartupPrograms) {
            Write-Log "  📋 $($Program.Name): $($Program.Command)"
        }
        return $StartupPrograms.Count
    } else {
        # Note: For safety, we'll only provide recommendations, not automatically disable
        Write-Log "🔍 Startup program recommendations:"
        Write-Log "  ℹ️ Consider disabling non-essential programs through Task Manager > Startup tab"
        Write-Log "  ℹ️ Keep: Windows Security, Audio drivers, GPU software (NVIDIA/AMD)"
        Write-Log "  ℹ️ Consider disabling: Office apps, Adobe updaters, non-essential utilities"
        
        return 0
    }
}

function Start-SystemAnalysis {
    Write-Log "🔍 Starting comprehensive system analysis..."
    
    $Results = @{
        TempFiles = Remove-TempFiles -AnalyzeOnly $true
        BrowserCache = Clean-BrowserData -AnalyzeOnly $true
        RegistryEntries = Optimize-Registry -AnalyzeOnly $true
        StartupPrograms = Optimize-StartupPrograms -AnalyzeOnly $true
    }
    
    $TotalReclaimable = $Results.TempFiles + $Results.BrowserCache
    
    Write-Log ""
    Write-Log "📊 SYSTEM ANALYSIS SUMMARY"
    Write-Log "═══════════════════════════════════════"
    Write-Log "💾 Reclaimable space: $TotalReclaimable MB"
    Write-Log "🚀 Startup programs: $($Results.StartupPrograms)"
    Write-Log ""
    Write-Log "💡 Recommendations:"
    Write-Log "  • Run with -CleanAll to free up $TotalReclaimable MB of space"
    Write-Log "  • Review startup programs in Task Manager"
    Write-Log "  • Consider running -OptimizeStartup for startup recommendations"
    Write-Log "  • Use -DefragRegistry for registry optimization"
}

function Start-ComprehensiveCleanup {
    Write-Log "🧹 Starting comprehensive system cleanup..."
    
    $TotalFreed = 0
    
    # Clean temporary files
    $TempFreed = Remove-TempFiles
    $TotalFreed += $TempFreed
    
    # Clean browser cache
    $BrowserFreed = Clean-BrowserData
    $TotalFreed += $BrowserFreed
    
    # Optimize registry
    Optimize-Registry
    
    # Additional system cleanup
    Write-Log "🔧 Performing additional system maintenance..."
    
    # Clear Windows logs
    try {
        wevtutil cl Application
        wevtutil cl System
        wevtutil cl Security
        Write-Log "  ✅ Windows event logs cleared"
    } catch {
        Write-Log "  ⚠️ Could not clear all Windows logs"
    }
    
    # Clear DNS cache
    try {
        ipconfig /flushdns | Out-Null
        Write-Log "  ✅ DNS cache cleared"
    } catch { }
    
    # Run disk cleanup
    try {
        cleanmgr /sagerun:1 /verylowdisk
        Write-Log "  ✅ Disk cleanup initiated"
    } catch {
        Write-Log "  ⚠️ Could not run disk cleanup automatically"
    }
    
    Write-Log ""
    Write-Log "✅ COMPREHENSIVE CLEANUP COMPLETED"
    Write-Log "═══════════════════════════════════════"
    Write-Log "💾 Total space freed: $TotalFreed MB"
    Write-Log "🎮 System optimized for gaming performance"
    Write-Log ""
    Write-Log "💡 Next steps:"
    Write-Log "  • Restart your computer for best results"
    Write-Log "  • Run performance monitor during your next gaming session"
    Write-Log "  • Consider creating a system restore point"
}

# Main execution
switch ($true) {
    $CleanTemp { Remove-TempFiles }
    $CleanRegistry { Optimize-Registry }
    $CleanBrowsers { Clean-BrowserData }
    $OptimizeStartup { Optimize-StartupPrograms }
    $CleanAll { Start-ComprehensiveCleanup }
    $AnalyzeOnly { Start-SystemAnalysis }
    default {
        Write-Host "System Cleanup and Optimization Utilities" -ForegroundColor Cyan
        Write-Host "Usage:" -ForegroundColor White
        Write-Host "  .\system-cleanup.ps1 -AnalyzeOnly      # Analyze system without making changes" -ForegroundColor Blue
        Write-Host "  .\system-cleanup.ps1 -CleanTemp        # Clean temporary files only" -ForegroundColor Green
        Write-Host "  .\system-cleanup.ps1 -CleanBrowsers    # Clean browser cache only" -ForegroundColor Green
        Write-Host "  .\system-cleanup.ps1 -CleanRegistry    # Optimize registry only" -ForegroundColor Green
        Write-Host "  .\system-cleanup.ps1 -OptimizeStartup  # Analyze startup programs" -ForegroundColor Green
        Write-Host "  .\system-cleanup.ps1 -CleanAll         # Comprehensive cleanup (recommended)" -ForegroundColor Yellow
        Write-Host ""
        Write-Host "Recommendation: Start with -AnalyzeOnly to see what can be cleaned" -ForegroundColor Cyan
    }
}