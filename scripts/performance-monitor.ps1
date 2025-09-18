# Real-time Performance Monitor for Gaming
# Monitors system performance and provides real-time feedback during gaming sessions

param(
    [switch]$Start,
    [switch]$Stop,
    [switch]$Status,
    [int]$Duration = 0,
    [int]$Interval = 2
)

$LogFile = "$PSScriptRoot\..\logs\performance-monitor.log"
$PerfDataFile = "$PSScriptRoot\..\logs\performance-data.csv"
$RunningFile = "$PSScriptRoot\..\logs\monitor.running"

function Write-Log {
    param([string]$Message)
    $Timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    "$Timestamp - $Message" | Out-File -FilePath $LogFile -Append
    Write-Host $Message
}

function Initialize-PerformanceCounters {
    $Script:Counters = @{
        CPU = "\Processor(_Total)\% Processor Time"
        Memory = "\Memory\Available MBytes"
        DiskRead = "\PhysicalDisk(_Total)\Disk Read Bytes/sec"
        DiskWrite = "\PhysicalDisk(_Total)\Disk Write Bytes/sec"
        NetworkIn = "\Network Interface(*)\Bytes Received/sec"
        NetworkOut = "\Network Interface(*)\Bytes Sent/sec"
    }
}

function Get-GPUInfo {
    try {
        $GPUData = nvidia-smi --query-gpu=utilization.gpu,memory.used,memory.total,temperature.gpu,power.draw,clocks.current.graphics,clocks.current.memory --format=csv,noheader,nounits
        if ($GPUData) {
            $Values = $GPUData.Split(',')
            return @{
                Utilization = [int]$Values[0].Trim()
                MemoryUsed = [int]$Values[1].Trim()
                MemoryTotal = [int]$Values[2].Trim()
                Temperature = [int]$Values[3].Trim()
                PowerDraw = [float]$Values[4].Trim()
                GraphicsClock = [int]$Values[5].Trim()
                MemoryClock = [int]$Values[6].Trim()
            }
        }
    } catch {
        return @{
            Utilization = 0
            MemoryUsed = 0
            MemoryTotal = 0
            Temperature = 0
            PowerDraw = 0
            GraphicsClock = 0
            MemoryClock = 0
        }
    }
}

function Get-SystemPerformance {
    try {
        # Get CPU usage
        $CPU = Get-Counter $Script:Counters.CPU -SampleInterval 1 -MaxSamples 1 -ErrorAction SilentlyContinue
        $CPUUsage = if ($CPU) { [math]::Round($CPU.CounterSamples.CookedValue, 1) } else { 0 }
        
        # Get Memory info
        $Memory = Get-Counter $Script:Counters.Memory -SampleInterval 1 -MaxSamples 1 -ErrorAction SilentlyContinue
        $AvailableMemory = if ($Memory) { [math]::Round($Memory.CounterSamples.CookedValue) } else { 0 }
        $TotalMemory = [math]::Round((Get-CimInstance Win32_ComputerSystem).TotalPhysicalMemory / 1MB)
        $MemoryUsage = [math]::Round((($TotalMemory - $AvailableMemory) / $TotalMemory) * 100, 1)
        
        # Get Disk I/O
        $DiskRead = Get-Counter $Script:Counters.DiskRead -SampleInterval 1 -MaxSamples 1 -ErrorAction SilentlyContinue
        $DiskWrite = Get-Counter $Script:Counters.DiskWrite -SampleInterval 1 -MaxSamples 1 -ErrorAction SilentlyContinue
        $DiskReadMB = if ($DiskRead) { [math]::Round($DiskRead.CounterSamples.CookedValue / 1MB, 1) } else { 0 }
        $DiskWriteMB = if ($DiskWrite) { [math]::Round($DiskWrite.CounterSamples.CookedValue / 1MB, 1) } else { 0 }
        
        # Get GPU info
        $GPU = Get-GPUInfo
        
        return @{
            Timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
            CPU = $CPUUsage
            MemoryUsage = $MemoryUsage
            AvailableMemory = $AvailableMemory
            DiskReadMB = $DiskReadMB
            DiskWriteMB = $DiskWriteMB
            GPU = $GPU
        }
    } catch {
        Write-Log "Error getting performance data: $($_.Exception.Message)"
        return $null
    }
}

function Display-PerformanceData {
    param($PerfData)
    
    if (-not $PerfData) { return }
    
    Clear-Host
    
    Write-Host "═══════════════════════════════════════════════════════════════" -ForegroundColor Cyan
    Write-Host "🎮 GAMING PERFORMANCE MONITOR - $(Get-Date -Format 'HH:mm:ss')" -ForegroundColor Cyan
    Write-Host "═══════════════════════════════════════════════════════════════" -ForegroundColor Cyan
    Write-Host ""
    
    # CPU Status
    $CPUColor = if ($PerfData.CPU -lt 70) { "Green" } elseif ($PerfData.CPU -lt 85) { "Yellow" } else { "Red" }
    Write-Host "🔥 CPU Usage: " -NoNewline
    Write-Host "$($PerfData.CPU)%" -ForegroundColor $CPUColor
    
    # Memory Status
    $MemColor = if ($PerfData.MemoryUsage -lt 70) { "Green" } elseif ($PerfData.MemoryUsage -lt 85) { "Yellow" } else { "Red" }
    Write-Host "💾 Memory: " -NoNewline
    Write-Host "$($PerfData.MemoryUsage)% used" -ForegroundColor $MemColor -NoNewline
    Write-Host " ($($PerfData.AvailableMemory) MB available)"
    
    # GPU Status
    $GPUColor = if ($PerfData.GPU.Utilization -lt 80) { "Green" } elseif ($PerfData.GPU.Utilization -lt 95) { "Yellow" } else { "Red" }
    Write-Host "🎯 GPU Usage: " -NoNewline
    Write-Host "$($PerfData.GPU.Utilization)%" -ForegroundColor $GPUColor
    
    $TempColor = if ($PerfData.GPU.Temperature -lt 70) { "Green" } elseif ($PerfData.GPU.Temperature -lt 80) { "Yellow" } else { "Red" }
    Write-Host "🌡️  GPU Temp: " -NoNewline
    Write-Host "$($PerfData.GPU.Temperature)°C" -ForegroundColor $TempColor
    
    Write-Host "⚡ GPU Power: $($PerfData.GPU.PowerDraw)W"
    Write-Host "📊 GPU Memory: $($PerfData.GPU.MemoryUsed)MB / $($PerfData.GPU.MemoryTotal)MB"
    Write-Host "⚙️  GPU Clocks: $($PerfData.GPU.GraphicsClock)MHz (Graphics) | $($PerfData.GPU.MemoryClock)MHz (Memory)"
    
    # Disk I/O
    Write-Host "💿 Disk I/O: Read $($PerfData.DiskReadMB) MB/s | Write $($PerfData.DiskWriteMB) MB/s"
    
    Write-Host ""
    Write-Host "───────────────────────────────────────────────────────────────" -ForegroundColor DarkGray
    Write-Host "Press Ctrl+C to stop monitoring" -ForegroundColor Gray
    Write-Host "───────────────────────────────────────────────────────────────" -ForegroundColor DarkGray
}

function Save-PerformanceData {
    param($PerfData)
    
    if (-not $PerfData) { return }
    
    # Create CSV header if file doesn't exist
    if (-not (Test-Path $PerfDataFile)) {
        "Timestamp,CPU,MemoryUsage,AvailableMemory,DiskReadMB,DiskWriteMB,GPUUsage,GPUTemp,GPUPower,GPUMemoryUsed" | Out-File $PerfDataFile
    }
    
    # Append performance data
    "$($PerfData.Timestamp),$($PerfData.CPU),$($PerfData.MemoryUsage),$($PerfData.AvailableMemory),$($PerfData.DiskReadMB),$($PerfData.DiskWriteMB),$($PerfData.GPU.Utilization),$($PerfData.GPU.Temperature),$($PerfData.GPU.PowerDraw),$($PerfData.GPU.MemoryUsed)" | Out-File $PerfDataFile -Append
}

function Start-PerformanceMonitoring {
    param([int]$Duration, [int]$Interval)
    
    Write-Log "🚀 Starting performance monitoring..."
    Write-Log "Duration: $(if ($Duration -eq 0) { 'Continuous' } else { "$Duration seconds" })"
    Write-Log "Interval: $Interval seconds"
    
    # Create running indicator file
    "Performance monitoring started at $(Get-Date)" | Out-File $RunningFile
    
    Initialize-PerformanceCounters
    
    $StartTime = Get-Date
    $SampleCount = 0
    
    try {
        while ($true) {
            $SampleCount++
            $PerfData = Get-SystemPerformance
            
            if ($PerfData) {
                Display-PerformanceData $PerfData
                Save-PerformanceData $PerfData
            }
            
            # Check if duration limit reached
            if ($Duration -gt 0) {
                $ElapsedSeconds = (Get-Date) - $StartTime | Select-Object -ExpandProperty TotalSeconds
                if ($ElapsedSeconds -ge $Duration) {
                    Write-Log "Monitoring duration of $Duration seconds completed."
                    break
                }
            }
            
            Start-Sleep -Seconds $Interval
        }
    } catch {
        Write-Log "Monitoring stopped: $($_.Exception.Message)"
    } finally {
        # Clean up
        if (Test-Path $RunningFile) {
            Remove-Item $RunningFile -Force
        }
        Write-Log "Performance monitoring ended. Total samples: $SampleCount"
    }
}

function Stop-PerformanceMonitoring {
    if (Test-Path $RunningFile) {
        Remove-Item $RunningFile -Force
        Write-Log "Performance monitoring stopped."
    } else {
        Write-Log "No active monitoring session found."
    }
}

function Get-MonitoringStatus {
    if (Test-Path $RunningFile) {
        $StartInfo = Get-Content $RunningFile
        Write-Host "🟢 Performance monitoring is ACTIVE" -ForegroundColor Green
        Write-Host "   $StartInfo"
        
        # Show latest performance data
        if (Test-Path $PerfDataFile) {
            $LatestData = Get-Content $PerfDataFile | Select-Object -Last 1
            if ($LatestData -and $LatestData -ne "Timestamp,CPU,MemoryUsage,AvailableMemory,DiskReadMB,DiskWriteMB,GPUUsage,GPUTemp,GPUPower,GPUMemoryUsed") {
                $Data = $LatestData.Split(',')
                Write-Host "   Latest readings:"
                Write-Host "   - CPU: $($Data[1])% | Memory: $($Data[2])% | GPU: $($Data[6])% | GPU Temp: $($Data[7])°C"
            }
        }
    } else {
        Write-Host "🔴 Performance monitoring is INACTIVE" -ForegroundColor Red
        
        # Show summary of last session if available
        if (Test-Path $PerfDataFile) {
            $LineCount = (Get-Content $PerfDataFile | Measure-Object -Line).Lines - 1
            if ($LineCount -gt 0) {
                Write-Host "   Last monitoring session captured $LineCount data points"
                Write-Host "   Data saved to: $PerfDataFile"
            }
        }
    }
}

# Main execution
switch ($true) {
    $Start { Start-PerformanceMonitoring -Duration $Duration -Interval $Interval }
    $Stop { Stop-PerformanceMonitoring }
    $Status { Get-MonitoringStatus }
    default {
        Write-Host "Gaming Performance Monitor" -ForegroundColor Cyan
        Write-Host "Usage:" -ForegroundColor White
        Write-Host "  .\performance-monitor.ps1 -Start                    # Start continuous monitoring" -ForegroundColor Green
        Write-Host "  .\performance-monitor.ps1 -Start -Duration 300      # Monitor for 5 minutes" -ForegroundColor Green
        Write-Host "  .\performance-monitor.ps1 -Start -Interval 1        # Sample every 1 second" -ForegroundColor Green
        Write-Host "  .\performance-monitor.ps1 -Stop                     # Stop monitoring" -ForegroundColor Yellow
        Write-Host "  .\performance-monitor.ps1 -Status                   # Check monitoring status" -ForegroundColor Blue
        Write-Host ""
        Write-Host "Examples:" -ForegroundColor Cyan
        Write-Host "  Monitor during a 30-minute gaming session:" -ForegroundColor Gray
        Write-Host "  .\performance-monitor.ps1 -Start -Duration 1800 -Interval 2" -ForegroundColor Gray
    }
}