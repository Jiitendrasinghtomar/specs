Clear-Host

Write-Host "==========================================" -ForegroundColor Cyan
Write-Host "      SYSTEM HARDWARE INFORMATION"
Write-Host "==========================================" -ForegroundColor Cyan

# CPU Information
$CPU = Get-CimInstance Win32_Processor

$CPUName = $CPU.Name

if ($CPUName -match "Intel") {
    $ProcessorClass = "Intel"
}
elseif ($CPUName -match "AMD") {
    $ProcessorClass = "Ryzen/AMD"
}
else {
    $ProcessorClass = "Unknown"
}

# RAM Information
$RAMModules = Get-CimInstance Win32_PhysicalMemory
$TotalRAMGB = [math]::Round(($RAMModules | Measure-Object Capacity -Sum).Sum / 1GB,2)

$RAMSpeed = ($RAMModules | Select-Object -ExpandProperty Speed | Sort-Object -Descending | Select-Object -First 1)

# RAM Slot Information
$MemArray = Get-CimInstance Win32_PhysicalMemoryArray
$TotalSlots = ($MemArray | Measure-Object MemoryDevices -Sum).Sum
$UsedSlots = ($RAMModules | Measure-Object).Count
$FreeSlots = $TotalSlots - $UsedSlots

# Graphics Card Information
$GPU = Get-CimInstance Win32_VideoController | Select-Object -First 1
$GPUName = $GPU.Name

if ($GPUName -match "RTX") {
    $GPUClass = "NVIDIA RTX"
}
elseif ($GPUName -match "GTX") {
    $GPUClass = "NVIDIA GTX"
}
elseif ($GPUName -match "Radeon") {
    $GPUClass = "AMD Radeon"
}
elseif ($GPUName -match "Intel") {
    $GPUClass = "Intel Integrated"
}
else {
    $GPUClass = "Unknown"
}

# Disk Information
$Disks = Get-PhysicalDisk -ErrorAction SilentlyContinue

if ($Disks) {
    $DiskInfo = foreach ($Disk in $Disks) {
        [PSCustomObject]@{
            Model    = $Disk.FriendlyName
            Type     = $Disk.MediaType
            Capacity = "{0:N2} GB" -f ($Disk.Size / 1GB)
        }
    }
}
else {
    $DiskInfo = Get-CimInstance Win32_DiskDrive | ForEach-Object {
        [PSCustomObject]@{
            Model    = $_.Model
            Type     = "Unknown"
            Capacity = "{0:N2} GB" -f ($_.Size / 1GB)
        }
    }
}

# Display Information
$Monitors = Get-CimInstance -Namespace root\wmi -ClassName WmiMonitorBasicDisplayParams -ErrorAction SilentlyContinue

if ($Monitors) {
    $ScreenSize = foreach ($Monitor in $Monitors) {
        $WidthCM = $Monitor.MaxHorizontalImageSize
        $HeightCM = $Monitor.MaxVerticalImageSize

        if ($WidthCM -gt 0 -and $HeightCM -gt 0) {
            [math]::Round(
                [math]::Sqrt(($WidthCM/2.54)*($WidthCM/2.54) + ($HeightCM/2.54)*($HeightCM/2.54)),
                1
            )
        }
    }
}
else {
    $ScreenSize = "Not Available"
}

# Virtualization Support
$Virtualization = if ($CPU.VirtualizationFirmwareEnabled) {
    "Enabled"
}
else {
    "Disabled / Not Supported"
}

# HDD Speed (Rotation Speed)
$DiskDrives = Get-CimInstance Win32_DiskDrive

$DiskSpeed = foreach ($Disk in $DiskDrives) {
    [PSCustomObject]@{
        Model = $Disk.Model
        RPM   = if ($Disk.MediaType -match "SSD") {
                    "SSD (No RPM)"
                }
                else {
                    "Unknown"
                }
    }
}

# Cooling System
$Cooling = "Unable to determine via standard WMI (Vendor-specific)"

# Output
Write-Host "`nCPU INFORMATION" -ForegroundColor Yellow
Write-Host "Processor Class      : $ProcessorClass"
Write-Host "Processor Name       : $($CPU.Name)"
Write-Host "CPU Family           : $($CPU.Description)"
Write-Host "Cores                : $($CPU.NumberOfCores)"
Write-Host "Threads              : $($CPU.NumberOfLogicalProcessors)"
Write-Host "Virtualization       : $Virtualization"

Write-Host "`nMEMORY INFORMATION" -ForegroundColor Yellow
Write-Host "RAM Capacity         : $TotalRAMGB GB"
Write-Host "RAM Speed            : $RAMSpeed MT/s"
Write-Host "Total RAM Slots      : $TotalSlots"
Write-Host "Used RAM Slots       : $UsedSlots"
Write-Host "Available Slots      : $FreeSlots"

Write-Host "`nGRAPHICS INFORMATION" -ForegroundColor Yellow
Write-Host "Graphics Card Class  : $GPUClass"
Write-Host "Graphics Card Series : $GPUName"

Write-Host "`nDISPLAY INFORMATION" -ForegroundColor Yellow
Write-Host "Screen Size          : $($ScreenSize -join ', ') Inch"

Write-Host "`nSTORAGE INFORMATION" -ForegroundColor Yellow
$DiskInfo | Format-Table -AutoSize

Write-Host "`nDISK SPEED INFORMATION" -ForegroundColor Yellow
$DiskSpeed | Format-Table -AutoSize

Write-Host "`nCOOLING INFORMATION" -ForegroundColor Yellow
Write-Host "Cooling System       : $Cooling"

Write-Host "`n=========================================="
Write-Host "Hardware Inventory Completed"
Write-Host "=========================================="