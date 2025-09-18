# Master Gaming Optimizer Control Script
# Centralized control for all gaming optimization features

param(
    [Parameter(Position=0)]
    [ValidateSet("status", "enable", "disable", "boost", "monitor", "clean", "config", "help")]
    [string]$Action = "help",
    
    [Parameter(Position=1)]
    [string]$Profile = "competitive",
    
    [switch]$Quick,
    [switch]$Deep,
    [switch]$AnalyzeOnly,
    [int]$Duration = 0
)

# Script paths
$ScriptPath = $PSScriptRoot
$GamingModeScript = "$ScriptPath\gaming-mode.ps1"
$FPSBoostScript = "$ScriptPath\fps-boost.ps1"
$PerformanceMonitorScript = "$ScriptPath\performance-monitor.ps1"
$SystemCleanupScript = "$ScriptPath\system-cleanup.ps1"
$ConfigFile = "$ScriptPath\..\configs\gaming-config.json"
$LogFile = "$ScriptPath\..\logs\master-control.log"

function Write-Log {
    param([string]$Message)
    $Timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    "$Timestamp - $Message" | Out-File -FilePath $LogFile -Append
    Write-Host $Message
}

function Show-Header {
    Clear-Host
    Write-Host "═══════════════════════════════════════════════════════════════" -ForegroundColor Cyan
    Write-Host "🎮 FPS GAMING OPTIMIZER - MASTER CONTROL" -ForegroundColor Cyan
    Write-Host "   Acer Predator PHN16-71 | i7-13700HX | RTX 4060" -ForegroundColor Gray
    Write-Host "═══════════════════════════════════════════════════════════════" -ForegroundColor Cyan
    Write-Host ""
}

function Get-SystemStatus {
    Show-Header
    Write-Host "📊 CURRENT SYSTEM STATUS" -ForegroundColor Yellow
    Write-Host "─────────────────────────────────────────────────────────────" -ForegroundColor DarkGray
    
    # Gaming Mode Status
    Write-Host "🎮 Gaming Mode:" -NoNewline
    try {
        & $GamingModeScript -Status 2>$null
    } catch {
        Write-Host " Status unavailable" -ForegroundColor Red
    }
    
    Write-Host ""
    
    # Performance Monitor Status
    Write-Host "📈 Performance Monitor:" -NoNewline
    try {
        & $PerformanceMonitorScript -Status 2>$null
    } catch {
        Write-Host " Status unavailable" -ForegroundColor Red
    }
    
    Write-Host ""
    
    # Quick system info
    Write-Host "💻 Quick System Info:" -ForegroundColor Yellow
    $Memory = Get-Counter "\Memory\Available MBytes" -SampleInterval 1 -MaxSamples 1 -ErrorAction SilentlyContinue
    if ($Memory) {
        $AvailableMB = [math]::Round($Memory.CounterSamples.CookedValue)
        $TotalMB = [math]::Round((Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory / 1MB)
        $UsedPercent = [math]::Round((($TotalMB - $AvailableMB) / $TotalMB) * 100, 1)
        Write-Host "   Memory: $UsedPercent% used ($AvailableMB MB available)" -ForegroundColor Green
    }
    
    # GPU info
    try {
        $GPUInfo = nvidia-smi --query-gpu=utilization.gpu,temperature.gpu --format=csv,noheader,nounits 2>$null
        if ($GPUInfo) {
            $Values = $GPUInfo.Split(',')
            $GPUUsage = $Values[0].Trim()
            $GPUTemp = $Values[1].Trim()
            Write-Host "   GPU: $GPUUsage% usage, $GPUTemp°C" -ForegroundColor Green
        }
    } catch {
        Write-Host "   GPU: Status unavailable" -ForegroundColor Yellow
    }
    
    Write-Host ""
    Write-Host "Use 'guardian-optimize help' for available commands" -ForegroundColor Cyan
}

function Enable-GamingOptimization {
    param([string]$ProfileName)
    
    Show-Header
    Write-Log "🚀 Enabling gaming optimization with profile: $ProfileName"
    
    Write-Host "🔧 ENABLING GAMING OPTIMIZATION" -ForegroundColor Green
    Write-Host "─────────────────────────────────────────────────────────────" -ForegroundColor DarkGray
    
    # Load configuration
    if (Test-Path $ConfigFile) {
        $Config = Get-Content $ConfigFile | ConvertFrom-Json
        $Profile = $Config.gamingProfiles.$ProfileName
        
        if ($Profile) {
            Write-Host "📋 Using profile: $($Profile.name)" -ForegroundColor Cyan
            Write-Host "   $($Profile.description)" -ForegroundColor Gray
        }
    }
    
    # Enable gaming mode
    Write-Host ""
    Write-Host "⚙️ Activating gaming mode..." -ForegroundColor Yellow
    try {
        & $GamingModeScript -Enable
        Write-Host "✅ Gaming mode activated" -ForegroundColor Green
    } catch {
        Write-Host "❌ Failed to activate gaming mode: $($_.Exception.Message)" -ForegroundColor Red
    }
    
    # Apply FPS boost
    Write-Host ""
    Write-Host "🚀 Applying FPS boost..." -ForegroundColor Yellow
    try {
        if ($Deep) {
            & $FPSBoostScript -Deep
        } else {
            & $FPSBoostScript -Quick
        }
        Write-Host "✅ FPS boost applied" -ForegroundColor Green
    } catch {
        Write-Host "❌ Failed to apply FPS boost: $($_.Exception.Message)" -ForegroundColor Red
    }
    
    Write-Host ""
    Write-Host "🎮 Gaming optimization enabled! Your system is ready for peak performance." -ForegroundColor Green
    Write-Host "💡 Tip: Run 'guardian-optimize monitor' to track performance during gaming." -ForegroundColor Cyan
}

function Disable-GamingOptimization {
    Show-Header
    Write-Log "🔄 Disabling gaming optimization"
    
    Write-Host "🔄 DISABLING GAMING OPTIMIZATION" -ForegroundColor Yellow
    Write-Host "─────────────────────────────────────────────────────────────" -ForegroundColor DarkGray
    
    # Revert FPS optimizations
    Write-Host "🔄 Reverting FPS optimizations..." -ForegroundColor Yellow
    try {
        & $FPSBoostScript -Revert
        Write-Host "✅ FPS optimizations reverted" -ForegroundColor Green
    } catch {
        Write-Host "❌ Failed to revert FPS optimizations: $($_.Exception.Message)" -ForegroundColor Red
    }
    
    # Disable gaming mode
    Write-Host ""
    Write-Host "⚙️ Deactivating gaming mode..." -ForegroundColor Yellow
    try {
        & $GamingModeScript -Disable
        Write-Host "✅ Gaming mode deactivated" -ForegroundColor Green
    } catch {
        Write-Host "❌ Failed to deactivate gaming mode: $($_.Exception.Message)" -ForegroundColor Red
    }
    
    Write-Host ""
    Write-Host "✅ Gaming optimization disabled. System restored to normal settings." -ForegroundColor Green
}

function Start-PerformanceMonitoring {
    param([int]$MonitorDuration)
    
    Show-Header
    Write-Host "📈 STARTING PERFORMANCE MONITORING" -ForegroundColor Blue
    Write-Host "─────────────────────────────────────────────────────────────" -ForegroundColor DarkGray
    
    Write-Host "🔍 Monitoring system performance..." -ForegroundColor Blue
    Write-Host "   Duration: $(if ($MonitorDuration -eq 0) { 'Continuous (Ctrl+C to stop)' } else { "$MonitorDuration seconds" })" -ForegroundColor Gray
    Write-Host "   Interval: 2 seconds" -ForegroundColor Gray
    Write-Host ""
    
    try {
        if ($MonitorDuration -gt 0) {
            & $PerformanceMonitorScript -Start -Duration $MonitorDuration
        } else {
            & $PerformanceMonitorScript -Start
        }
    } catch {
        Write-Host "❌ Failed to start performance monitoring: $($_.Exception.Message)" -ForegroundColor Red
    }
}

function Start-SystemCleanup {
    Show-Header
    Write-Host "🧹 SYSTEM CLEANUP AND OPTIMIZATION" -ForegroundColor Magenta
    Write-Host "─────────────────────────────────────────────────────────────" -ForegroundColor DarkGray
    
    try {
        if ($AnalyzeOnly) {
            Write-Host "🔍 Analyzing system for optimization opportunities..." -ForegroundColor Blue
            & $SystemCleanupScript -AnalyzeOnly
        } else {
            Write-Host "🧹 Performing system cleanup..." -ForegroundColor Magenta
            & $SystemCleanupScript -CleanAll
        }
    } catch {
        Write-Host "❌ Failed to perform system cleanup: $($_.Exception.Message)" -ForegroundColor Red
    }
}

function Show-Configuration {
    Show-Header
    Write-Host "⚙️ CONFIGURATION MANAGEMENT" -ForegroundColor Cyan
    Write-Host "─────────────────────────────────────────────────────────────" -ForegroundColor DarkGray
    
    if (Test-Path $ConfigFile) {
        $Config = Get-Content $ConfigFile | ConvertFrom-Json
        
        Write-Host "📋 Available Gaming Profiles:" -ForegroundColor Yellow
        foreach ($ProfileKey in $Config.gamingProfiles.PSObject.Properties.Name) {
            $Profile = $Config.gamingProfiles.$ProfileKey
            Write-Host "   🎮 $ProfileKey - $($Profile.name)" -ForegroundColor Green
            Write-Host "      $($Profile.description)" -ForegroundColor Gray
        }
        
        Write-Host ""
        Write-Host "🖥️ Hardware Profile:" -ForegroundColor Yellow
        $Hardware = $Config.hardwareProfiles.acerPredator
        Write-Host "   Model: $($Hardware.name)" -ForegroundColor Green
        Write-Host "   CPU: $($Hardware.cpu)" -ForegroundColor Green
        Write-Host "   GPU: $($Hardware.gpu)" -ForegroundColor Green
        Write-Host "   RAM: $($Hardware.ram)" -ForegroundColor Green
        
        Write-Host ""
        Write-Host "⚙️ Current Settings:" -ForegroundColor Yellow
        Write-Host "   Default Profile: $($Config.userPreferences.defaultProfile)" -ForegroundColor Green
        Write-Host "   Auto Optimization: $($Config.userPreferences.autoOptimization.enabled)" -ForegroundColor Green
        Write-Host "   Logging: $($Config.userPreferences.logging.enabled)" -ForegroundColor Green
        
    } else {
        Write-Host "❌ Configuration file not found: $ConfigFile" -ForegroundColor Red
    }
}

function Show-Help {
    Show-Header
    Write-Host "📚 AVAILABLE COMMANDS" -ForegroundColor White
    Write-Host "─────────────────────────────────────────────────────────────" -ForegroundColor DarkGray
    Write-Host ""
    Write-Host "📊 STATUS & MONITORING:" -ForegroundColor Yellow
    Write-Host "   guardian-optimize status                    # Show current system status" -ForegroundColor Green
    Write-Host "   guardian-optimize monitor                   # Start performance monitoring" -ForegroundColor Green
    Write-Host "   guardian-optimize monitor -Duration 1800    # Monitor for 30 minutes" -ForegroundColor Green
    Write-Host ""
    Write-Host "🎮 GAMING OPTIMIZATION:" -ForegroundColor Yellow
    Write-Host "   guardian-optimize enable                    # Enable gaming mode (competitive profile)" -ForegroundColor Green
    Write-Host "   guardian-optimize enable casual             # Enable gaming mode (casual profile)" -ForegroundColor Green
    Write-Host "   guardian-optimize enable streaming          # Enable gaming mode (streaming profile)" -ForegroundColor Green
    Write-Host "   guardian-optimize disable                   # Disable gaming mode" -ForegroundColor Green
    Write-Host ""
    Write-Host "🚀 PERFORMANCE BOOST:" -ForegroundColor Yellow
    Write-Host "   guardian-optimize boost -Quick              # Quick FPS boost (safe)" -ForegroundColor Green
    Write-Host "   guardian-optimize boost -Deep               # Deep optimization (advanced)" -ForegroundColor Green
    Write-Host ""
    Write-Host "🧹 SYSTEM MAINTENANCE:" -ForegroundColor Yellow
    Write-Host "   guardian-optimize clean -AnalyzeOnly        # Analyze system for cleanup" -ForegroundColor Green
    Write-Host "   guardian-optimize clean                     # Perform full system cleanup" -ForegroundColor Green
    Write-Host ""
    Write-Host "⚙️ CONFIGURATION:" -ForegroundColor Yellow
    Write-Host "   guardian-optimize config                    # Show current configuration" -ForegroundColor Green
    Write-Host ""
    Write-Host "💡 QUICK START EXAMPLES:" -ForegroundColor Cyan
    Write-Host "   # Optimize for competitive gaming:" -ForegroundColor Gray
    Write-Host "   guardian-optimize enable competitive" -ForegroundColor White
    Write-Host ""
    Write-Host "   # Monitor performance during gaming:" -ForegroundColor Gray
    Write-Host "   guardian-optimize monitor -Duration 1800" -ForegroundColor White
    Write-Host ""
    Write-Host "   # Clean system and optimize:" -ForegroundColor Gray
    Write-Host "   guardian-optimize clean; guardian-optimize boost -Deep" -ForegroundColor White
}

# Main execution logic
try {
    switch ($Action.ToLower()) {
        "status" { Get-SystemStatus }
        "enable" { Enable-GamingOptimization -ProfileName $Profile }
        "disable" { Disable-GamingOptimization }
        "boost" { 
            if ($Quick) {
                & $FPSBoostScript -Quick
            } elseif ($Deep) {
                & $FPSBoostScript -Deep
            } else {
                Write-Host "Please specify -Quick or -Deep for boost action" -ForegroundColor Yellow
                Show-Help
            }
        }
        "monitor" { Start-PerformanceMonitoring -MonitorDuration $Duration }
        "clean" { Start-SystemCleanup }
        "config" { Show-Configuration }
        "help" { Show-Help }
        default { Show-Help }
    }
} catch {
    Write-Log "Error executing action '$Action': $($_.Exception.Message)"
    Write-Host "❌ Error: $($_.Exception.Message)" -ForegroundColor Red
    Write-Host "Use 'guardian-optimize help' for usage information" -ForegroundColor Cyan
}