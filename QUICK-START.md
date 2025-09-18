# Quick Setup Guide

## 🚀 Get Started in 3 Steps

### Step 1: Open PowerShell as Administrator
1. Press `Win + X`
2. Select "Windows Terminal (Admin)" or "PowerShell (Admin)"
3. Click "Yes" when prompted by UAC

### Step 2: Navigate to Scripts Folder
```powershell
cd "C:\path\to\FPS-Gaming-Optimizer\scripts"
```

### Step 3: Enable Gaming Mode
```powershell
# For competitive FPS gaming (recommended)
.\guardian-optimize.ps1 enable competitive

# Check your system status
.\guardian-optimize.ps1 status
```

## 🎮 Essential Commands

```powershell
# Before gaming session
.\guardian-optimize.ps1 enable competitive
.\guardian-optimize.ps1 boost -Quick

# During gaming (in separate PowerShell window)
.\guardian-optimize.ps1 monitor -Duration 3600

# After gaming session
.\guardian-optimize.ps1 disable
```

## ⚡ One-Line Optimization
```powershell
# Complete optimization in one command
.\guardian-optimize.ps1 clean; .\guardian-optimize.ps1 enable competitive; .\guardian-optimize.ps1 boost -Deep
```

## 🔧 First-Time Setup

### Enable PowerShell Scripts
```powershell
Set-ExecutionPolicy RemoteSigned -Force
```

### Create Desktop Shortcut
1. Right-click desktop → New → Shortcut
2. Location: `powershell.exe -ExecutionPolicy Bypass -File "C:\path\to\scripts\guardian-optimize.ps1" status`
3. Name: "Gaming Optimizer"

### Verify NVIDIA Drivers
```powershell
nvidia-smi
```
If this fails, update your NVIDIA drivers from GeForce Experience.

## 🎯 Pro Tips

- **Always run as Administrator** - Required for system optimizations
- **Monitor first** - Run performance monitor during your first gaming session to see improvements
- **Use profiles** - Competitive for FPS games, Casual for RPGs, Streaming for broadcasting
- **Clean regularly** - Run system cleanup weekly for best performance

## ⚠️ Safety First

- Scripts create automatic restore points before major changes
- Use `-AnalyzeOnly` first to see what will be changed
- All optimizations can be reverted with the disable command
- Your system stability is the top priority

Ready to dominate your games! 🏆