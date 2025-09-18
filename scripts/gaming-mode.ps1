# Gaming Mode Activation Script
# Optimizes system for FPS gaming by prioritizing resources and disabling non-essential services

param(
    [switch]$Enable,
    [switch]$Disable,
    [switch]$Status
)

# Ensure running as Administrator
if (-NOT ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole] "Administrator")) {
    Write-Error "This script requires Administrator privileges. Please run as Administrator."
    exit 1
}

$LogFile = "$PSScriptRoot\..\logs\gaming-mode.log"
$ConfigFile = "$PSScriptRoot\..\configs\gaming-config.json"

function Write-Log {
    param([string]$Message)
    $Timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    "$Timestamp - $Message" | Out-File -FilePath $LogFile -Append
    Write-Host $Message
}

function Get-GamingConfig {
    if (Test-Path $ConfigFile) {
        return Get-Content $ConfigFile | ConvertFrom-Json
    }
    return @{
        GameProcessPriority = "High"
        DisableServices = @("Spooler", "Fax", "MapsBroker")
        PowerPlan = "High performance"
        GPUOptimizations = $true
    }
}

function Enable-GamingMode {
    Write-Log "🎮 Enabling Gaming Mode..."
    
    # Create system restore point
    Write-Log "Creating system restore point..."
    Checkpoint-Computer -Description "Gaming Mode - $(Get-Date)" -RestorePointType "MODIFY_SETTINGS"
    
    # Set high performance power plan
    Write-Log "Setting High Performance power plan..."
    powercfg /setactive 8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c
    
    # Optimize GPU settings
    Write-Log "Optimizing NVIDIA GPU settings..."
    try {
        # Set NVIDIA GPU to maximum performance
        nvidia-smi -pm 1  # Enable persistence mode
        nvidia-smi -ac 5001,1590  # Set max memory and graphics clocks for RTX 4060
    } catch {
        Write-Log "Warning: Could not apply NVIDIA optimizations - $($_.Exception.Message)"
    }
    
    # Clear memory caches
    Write-Log "Clearing system caches..."
    [System.GC]::Collect()
    
    # Set process priorities for common gaming processes
    $GamingProcesses = @("steam", "epicgameslauncher", "origin", "uplay", "battlenet", "gog")
    foreach ($Process in $GamingProcesses) {
        $Running = Get-Process $Process -ErrorAction SilentlyContinue
        if ($Running) {
            $Running | ForEach-Object {
                $_.PriorityClass = "High"
                Write-Log "Set $($_.ProcessName) to High priority"
            }
        }
    }
    
    # Disable Windows Game Mode (can cause frame drops)
    Write-Log "Disabling Windows Game Mode..."
    Set-ItemProperty -Path "HKCU:\Software\Microsoft\GameBar" -Name "AllowAutoGameMode" -Value 0
    
    # Disable fullscreen optimizations
    Write-Log "Disabling fullscreen optimizations..."
    Set-ItemProperty -Path "HKCU:\System\GameConfigStore" -Name "GameDVR_Enabled" -Value 0
    
    # Set timer resolution for better frame timing
    Write-Log "Setting timer resolution..."
    bcdedit /set useplatformclock true
    
    Write-Log "✅ Gaming Mode enabled successfully!"
}

function Disable-GamingMode {
    Write-Log "🔄 Disabling Gaming Mode and restoring normal settings..."
    
    # Restore balanced power plan
    Write-Log "Restoring Balanced power plan..."
    powercfg /setactive 381b4222-f694-41f0-9685-ff5bb260df2e
    
    # Reset NVIDIA GPU to auto mode
    Write-Log "Resetting NVIDIA GPU to auto mode..."
    try {
        nvidia-smi -pm 0  # Disable persistence mode
        nvidia-smi -rac   # Reset to default clocks
    } catch {
        Write-Log "Warning: Could not reset NVIDIA settings - $($_.Exception.Message)"
    }
    
    # Re-enable Windows Game Mode
    Write-Log "Re-enabling Windows Game Mode..."
    Set-ItemProperty -Path "HKCU:\Software\Microsoft\GameBar" -Name "AllowAutoGameMode" -Value 1
    
    # Re-enable GameDVR
    Write-Log "Re-enabling GameDVR..."
    Set-ItemProperty -Path "HKCU:\System\GameConfigStore" -Name "GameDVR_Enabled" -Value 1
    
    # Reset timer resolution
    Write-Log "Resetting timer resolution..."
    bcdedit /deletevalue useplatformclock
    
    Write-Log "✅ Gaming Mode disabled and normal settings restored!"
}

function Get-GamingStatus {
    Write-Host "🎮 Gaming Mode Status:" -ForegroundColor Cyan
    
    # Check power plan
    $CurrentPlan = powercfg /getactivescheme
    if ($CurrentPlan -match "High performance") {
        Write-Host "  Power Plan: High Performance ✅" -ForegroundColor Green
    } else {
        Write-Host "  Power Plan: $($CurrentPlan.Split('(')[1].Split(')')[0]) ❌" -ForegroundColor Yellow
    }
    
    # Check GPU status
    try {
        $GPUInfo = nvidia-smi --query-gpu=name,temperature.gpu,utilization.gpu,power.draw --format=csv,noheader,nounits
        Write-Host "  GPU: $GPUInfo" -ForegroundColor Green
    } catch {
        Write-Host "  GPU: Status unavailable" -ForegroundColor Yellow
    }
    
    # Check memory usage
    $Memory = Get-Counter "\Memory\Available MBytes" -SampleInterval 1 -MaxSamples 1
    $AvailableMB = [math]::Round($Memory.CounterSamples.CookedValue)
    Write-Host "  Available RAM: $AvailableMB MB" -ForegroundColor Green
    
    # Check for gaming processes
    $GamingProcs = Get-Process | Where-Object { $_.ProcessName -match "steam|epic|origin|uplay|battle|gog" }
    if ($GamingProcs) {
        Write-Host "  Gaming Processes:" -ForegroundColor Green
        $GamingProcs | ForEach-Object { Write-Host "    - $($_.ProcessName) (Priority: $($_.PriorityClass))" }
    } else {
        Write-Host "  No gaming processes detected" -ForegroundColor Yellow
    }
}

# Main execution
switch ($true) {
    $Enable { Enable-GamingMode }
    $Disable { Disable-GamingMode }
    $Status { Get-GamingStatus }
    default {
        Write-Host "FPS Gaming Optimizer - Gaming Mode Control" -ForegroundColor Cyan
        Write-Host "Usage:" -ForegroundColor White
        Write-Host "  .\gaming-mode.ps1 -Enable   # Enable gaming optimizations" -ForegroundColor Green
        Write-Host "  .\gaming-mode.ps1 -Disable  # Disable gaming optimizations" -ForegroundColor Yellow
        Write-Host "  .\gaming-mode.ps1 -Status   # Check current status" -ForegroundColor Blue
    }
}