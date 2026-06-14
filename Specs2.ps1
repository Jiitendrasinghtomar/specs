Clear-Host

Write-Host "Collecting Hardware Information..." -ForegroundColor Cyan

# CPU Information
$CPU = Get-CimInstance Win32_Processor

$CPUName = $CPU.Name
$Cores = $CPU.NumberOfCores
$Threads = $CPU.NumberOfLogicalProcessors
$CPUFamily = $CPU.Description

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
$RAMCapacityGB = [math]::Round(($RAMModules | Measure-Object Capacity -Sum).Sum / 1GB,2)

$RAMSpeed = ($RAMModules | Select-Object -First 1).Speed

# RAM Slot Availability
$MemArray = Get-CimInstance Win32_PhysicalMemoryArray
$TotalSlots = ($MemArray | Measure-Object MemoryDevices -Sum).Sum
$UsedSlots = ($RAMModules).Count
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

$GPUSeries = $GPUName

# Disk Information
$Disks = Get-PhysicalDisk -ErrorAction SilentlyContinue

if ($Disks) {
    $DiskType = ($Disks | Select-Object -First 1).MediaType
    $DiskCapacity = [math]::Round((($Disks | Measure-Object Size -Sum).Sum) / 1GB,2)
}
else {
    $DiskType = "Unknown"
    $DiskCapacity = "Unknown"
}

# HDD Speed (RPM)
$DiskDrive = Get-CimInstance Win32_DiskDrive | Select-Object -First 1
$HDDSpeed = if ($DiskDrive.RotationRate) {
    "$($DiskDrive.RotationRate) RPM"
}
else {
    "Not Available"
}

# Display Size
try {
    Add-Type -AssemblyName System.Windows.Forms
    $ScreenWidth = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds.Width
    $ScreenHeight = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds.Height

    $Monitor = Get-CimInstance -Namespace root\wmi -ClassName WmiMonitorBasicDisplayParams -ErrorAction Stop | Select-Object -First 1

    $WidthCM = $Monitor.MaxHorizontalImageSize
    $HeightCM = $Monitor.MaxVerticalImageSize

    if ($WidthCM -gt 0 -and $HeightCM -gt 0) {
        $DisplaySize = [math]::Round(([math]::Sqrt(($WidthCM * $WidthCM) + ($HeightCM * $HeightCM))) / 2.54,1)
        $DisplaySize = "$DisplaySize Inch"
    }
    else {
        $DisplaySize = "Not Available"
    }
}
catch {
    $DisplaySize = "Not Available"
}

# Virtualization Support
$Virtualization = if ($CPU.VirtualizationFirmwareEnabled) {
    "Supported and Enabled"
}
elseif ($CPU.VMMonitorModeExtensions) {
    "Supported"
}
else {
    "Not Supported"
}

# Cooling System
try {
    $Cooling = Get-CimInstance Win32_Fan -ErrorAction Stop
    if ($Cooling) {
        $CoolingSystem = "Fan Based"
    }
    else {
        $CoolingSystem = "Not Available"
    }
}
catch {
    $CoolingSystem = "Not Available"
}

# Windows Version
$OS = Get-CimInstance Win32_OperatingSystem

switch -Wildcard ($OS.Caption) {
    "*Windows 11*" {$WindowsVersion = "Windows 11"}
    "*Windows 10*" {$WindowsVersion = "Windows 10"}
    default {$WindowsVersion = $OS.Caption}
}

# Output
$Result = [PSCustomObject]@{
    "Processor Class"        = $ProcessorClass
    "CPU Family"             = $CPUFamily
    "CPU Model"              = $CPUName
    "Cores"                  = $Cores
    "Threads"                = $Threads
    "RAM Capacity (GB)"      = $RAMCapacityGB
    "RAM Speed (MT/s)"       = $RAMSpeed
    "RAM Slots Used"         = $UsedSlots
    "RAM Slots Free"         = $FreeSlots
    "Graphics Card Class"    = $GPUClass
    "Graphics Card Series"   = $GPUSeries
    "Disk Type"              = $DiskType
    "Disk Capacity (GB)"     = $DiskCapacity
    "Disk Speed"             = $HDDSpeed
    "Display Size"           = $DisplaySize
    "Virtualization"         = $Virtualization
    "Cooling System"         = $CoolingSystem
    "Windows Version"        = $WindowsVersion
}

$Result | Format-List