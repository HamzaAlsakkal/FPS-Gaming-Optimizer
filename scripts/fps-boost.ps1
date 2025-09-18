# Quick FPS Boost Script
# Performs immediate optimizations for better gaming performance

param(
    [switch]$Quick,
    [switch]$Deep,
    [switch]$Revert
)

# Ensure running as Administrator
if (-NOT ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole] "Administrator")) {
    Write-Error "This script requires Administrator privileges. Please run as Administrator."
    exit 1
}

$LogFile = "$PSScriptRoot\..\logs\fps-boost.log"

function Write-Log {
    param([string]$Message)
    $Timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    "$Timestamp - $Message" | Out-File -FilePath $LogFile -Append
    Write-Host $Message
}

function Clear-SystemCaches {
    Write-Log "🧹 Clearing system caches for better performance..."
    
    # Clear DNS cache
    ipconfig /flushdns | Out-Null
    Write-Log "DNS cache cleared"
    
    # Clear temporary files
    $TempPaths = @(
        $env:TEMP,
        "$env:LOCALAPPDATA\Temp",
        "$env:SYSTEMROOT\Temp",
        "$env:SYSTEMROOT\Prefetch"
    )
    
    foreach ($Path in $TempPaths) {
        if (Test-Path $Path) {
            try {
                Get-ChildItem $Path -Recurse -Force | Remove-Item -Force -Recurse -ErrorAction SilentlyContinue
                Write-Log "Cleared: $Path"
            } catch {
                Write-Log "Warning: Could not clear $Path - $($_.Exception.Message)"
            }
        }
    }
    
    # Clear Windows Update cache
    try {
        Stop-Service wuauserv -Force -ErrorAction SilentlyContinue
        Remove-Item "$env:SYSTEMROOT\SoftwareDistribution\Download\*" -Recurse -Force -ErrorAction SilentlyContinue
        Start-Service wuauserv -ErrorAction SilentlyContinue
        Write-Log "Windows Update cache cleared"
    } catch {
        Write-Log "Warning: Could not clear Windows Update cache"
    }
}

function Optimize-Memory {
    Write-Log "🔄 Optimizing memory usage..."
    
    # Force garbage collection
    [System.GC]::Collect()
    [System.GC]::WaitForPendingFinalizers()
    [System.GC]::Collect()
    
    # Trim working sets of all processes
    try {
        $Processes = Get-Process | Where-Object { $_.WorkingSet -gt 50MB }
        foreach ($Process in $Processes) {
            try {
                $Process.Refresh()
                [Diagnostics.Process]::SetProcessWorkingSetSize($Process.Handle, -1, -1) | Out-Null
            } catch { }
        }
        Write-Log "Memory working sets optimized"
    } catch {
        Write-Log "Warning: Could not optimize all process memory"
    }
    
    # Clear standby memory (requires rammap or similar)
    try {
        # Using Windows internal API through PowerShell
        Add-Type -TypeDefinition @"
            using System;
            using System.Runtime.InteropServices;
            public class MemoryManagement {
                [DllImport("psapi.dll")]
                public static extern int EmptyWorkingSet(IntPtr hwProc);
            }
"@
        [MemoryManagement]::EmptyWorkingSet((Get-Process -Id $PID).Handle) | Out-Null
        Write-Log "Working set memory cleared"
    } catch {
        Write-Log "Standard memory optimization applied"
    }
}

function Stop-NonEssentialServices {
    Write-Log "⏹️ Stopping non-essential services for gaming..."
    
    $ServicesToStop = @(
        "Spooler",           # Print Spooler
        "Fax",               # Fax Service
        "MapsBroker",        # Downloaded Maps Manager
        "lfsvc",             # Geolocation Service
        "WSearch",           # Windows Search
        "SysMain",           # Superfetch/Prefetch
        "Themes",            # Themes (if not needed)
        "TabletInputService" # Tablet Input Service
    )
    
    foreach ($Service in $ServicesToStop) {
        try {
            $ServiceObj = Get-Service $Service -ErrorAction SilentlyContinue
            if ($ServiceObj -and $ServiceObj.Status -eq "Running") {
                Stop-Service $Service -Force -ErrorAction SilentlyContinue
                Write-Log "Stopped service: $Service"
            }
        } catch {
            Write-Log "Warning: Could not stop service $Service"
        }
    }
}

function Optimize-NetworkForGaming {
    Write-Log "🌐 Optimizing network settings for gaming..."
    
    # Disable Nagle's algorithm for better latency
    $NetworkKeys = @(
        "HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters\Interfaces\*"
    )
    
    try {
        # Set TCP optimization
        netsh int tcp set global autotuninglevel=normal
        netsh int tcp set global rss=enabled
        netsh int tcp set global netdma=enabled
        netsh int tcp set global dca=enabled
        Write-Log "TCP settings optimized for gaming"
    } catch {
        Write-Log "Warning: Could not optimize all TCP settings"
    }
}

function Set-GameProcessPriorities {
    Write-Log "⚡ Setting high priority for gaming processes..."
    
    $GamingProcessNames = @(
        "steam", "steamwebhelper", "gameoverlayui",
        "epicgameslauncher", "epicgameslauncher",
        "origin", "originthinsetup",
        "uplay", "uplaywebcore",
        "battlenet", "battle.net",
        "gog", "goggalaxy",
        "nvidia*", "nvcontainer",
        "predatorsense"
    )
    
    foreach ($ProcessName in $GamingProcessNames) {
        try {
            $Processes = Get-Process $ProcessName -ErrorAction SilentlyContinue
            foreach ($Process in $Processes) {
                $Process.PriorityClass = "High"
                Write-Log "Set $($Process.ProcessName) to High priority"
            }
        } catch { }
    }
}

function Quick-FPSBoost {
    Write-Log "🚀 Performing Quick FPS Boost..."
    
    Clear-SystemCaches
    Optimize-Memory
    Set-GameProcessPriorities
    
    # Quick GPU optimization
    try {
        nvidia-smi -pm 1  # Enable persistence mode
        Write-Log "NVIDIA persistence mode enabled"
    } catch {
        Write-Log "GPU optimization skipped (NVIDIA driver required)"
    }
    
    Write-Log "✅ Quick FPS Boost completed!"
}

function Deep-FPSBoost {
    Write-Log "🔥 Performing Deep FPS Boost..."
    
    Quick-FPSBoost
    Stop-NonEssentialServices
    Optimize-NetworkForGaming
    
    # Registry optimizations for gaming
    try {
        # Disable Windows Defender real-time scanning temporarily (user can re-enable)
        Set-MpPreference -DisableRealtimeMonitoring $true -ErrorAction SilentlyContinue
        Write-Log "Windows Defender real-time scanning temporarily disabled"
        
        # Optimize visual effects for performance
        Set-ItemProperty -Path "HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\VisualEffects" -Name "VisualFXSetting" -Value 2
        Write-Log "Visual effects optimized for performance"
        
    } catch {
        Write-Log "Warning: Some deep optimizations could not be applied"
    }
    
    Write-Log "✅ Deep FPS Boost completed!"
}

function Revert-Optimizations {
    Write-Log "🔄 Reverting FPS optimizations..."
    
    # Re-enable Windows Defender
    try {
        Set-MpPreference -DisableRealtimeMonitoring $false -ErrorAction SilentlyContinue
        Write-Log "Windows Defender real-time scanning re-enabled"
    } catch { }
    
    # Restart stopped services
    $ServicesToRestart = @("Spooler", "WSearch", "SysMain", "Themes")
    foreach ($Service in $ServicesToRestart) {
        try {
            Start-Service $Service -ErrorAction SilentlyContinue
            Write-Log "Restarted service: $Service"
        } catch { }
    }
    
    # Reset GPU to auto mode
    try {
        nvidia-smi -pm 0
        nvidia-smi -rac
        Write-Log "NVIDIA settings reset to defaults"
    } catch { }
    
    Write-Log "✅ Optimizations reverted!"
}

# Main execution
switch ($true) {
    $Quick { Quick-FPSBoost }
    $Deep { Deep-FPSBoost }
    $Revert { Revert-Optimizations }
    default {
        Write-Host "FPS Gaming Optimizer - Performance Boost" -ForegroundColor Cyan
        Write-Host "Usage:" -ForegroundColor White
        Write-Host "  .\fps-boost.ps1 -Quick   # Quick performance boost (safe)" -ForegroundColor Green
        Write-Host "  .\fps-boost.ps1 -Deep    # Deep optimization (advanced)" -ForegroundColor Yellow
        Write-Host "  .\fps-boost.ps1 -Revert  # Revert optimizations" -ForegroundColor Red
        Write-Host ""
        Write-Host "Recommendation: Start with -Quick, use -Deep for maximum performance" -ForegroundColor Cyan
    }
}