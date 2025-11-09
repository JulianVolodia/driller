# Driller Setup Script for Windows
# This script sets up driller for vulnerability research on Windows
#
# Usage: Run in PowerShell as Administrator
#   Set-ExecutionPolicy Bypass -Scope Process -Force
#   .\setup_windows.ps1
#
# Requirements: Windows 10/11 (64-bit)

#Requires -RunAsAdministrator

Write-Host "==========================================" -ForegroundColor Cyan
Write-Host "Driller Setup for Windows" -ForegroundColor Cyan
Write-Host "==========================================" -ForegroundColor Cyan
Write-Host ""

$ErrorActionPreference = "Stop"

# Check Windows version
$osVersion = [System.Environment]::OSVersion.Version
if ($osVersion.Major -lt 10) {
    Write-Host "Error: Windows 10 or later required" -ForegroundColor Red
    exit 1
}

Write-Host "[+] Detected Windows $($osVersion.Major).$($osVersion.Minor)" -ForegroundColor Green

# Check if Chocolatey is installed
Write-Host ""
Write-Host "Checking for Chocolatey package manager..." -ForegroundColor Yellow
if (!(Get-Command choco -ErrorAction SilentlyContinue)) {
    Write-Host "Installing Chocolatey..." -ForegroundColor Yellow
    Set-ExecutionPolicy Bypass -Scope Process -Force
    [System.Net.ServicePointManager]::SecurityProtocol = [System.Net.ServicePointManager]::SecurityProtocol -bor 3072
    Invoke-Expression ((New-Object System.Net.WebClient).DownloadString('https://community.chocolatey.org/install.ps1'))

    # Refresh environment
    $env:Path = [System.Environment]::GetEnvironmentVariable("Path","Machine") + ";" + [System.Environment]::GetEnvironmentVariable("Path","User")
} else {
    Write-Host "[+] Chocolatey is installed" -ForegroundColor Green
}

# Update Chocolatey
Write-Host ""
Write-Host "Updating Chocolatey..." -ForegroundColor Yellow
choco upgrade chocolatey -y

# Install system dependencies
Write-Host ""
Write-Host "Installing system dependencies..." -ForegroundColor Yellow

# Python 3
Write-Host "Installing Python 3..." -ForegroundColor Yellow
choco install python3 -y

# Git
Write-Host "Installing Git..." -ForegroundColor Yellow
choco install git -y

# Visual Studio Build Tools (needed for compiling Python packages)
Write-Host "Installing Visual Studio Build Tools..." -ForegroundColor Yellow
choco install visualstudio2022buildtools -y
choco install visualstudio2022-workload-vctools -y

# CMake
Write-Host "Installing CMake..." -ForegroundColor Yellow
choco install cmake -y

# Redis (for distributed fuzzing)
Write-Host "Installing Redis..." -ForegroundColor Yellow
choco install redis-64 -y

# Install WinAFL (Windows AFL fork)
Write-Host ""
Write-Host "Installing WinAFL..." -ForegroundColor Yellow
$winaflPath = "C:\tools\winafl"
if (!(Test-Path $winaflPath)) {
    New-Item -ItemType Directory -Path "C:\tools" -Force | Out-Null
    git clone https://github.com/googleprojectzero/winafl.git $winaflPath

    # Build WinAFL
    Push-Location $winaflPath
    mkdir build -ErrorAction SilentlyContinue
    cd build
    cmake .. -G "Visual Studio 17 2022" -A x64
    cmake --build . --config Release
    Pop-Location

    Write-Host "[+] WinAFL installed to $winaflPath" -ForegroundColor Green
} else {
    Write-Host "[+] WinAFL already installed" -ForegroundColor Green
}

# Install DynamoRIO (needed for WinAFL)
Write-Host ""
Write-Host "Installing DynamoRIO..." -ForegroundColor Yellow
$dynamorioPath = "C:\tools\DynamoRIO"
if (!(Test-Path $dynamorioPath)) {
    $dynamorioUrl = "https://github.com/DynamoRIO/dynamorio/releases/download/release_10.0.0/DynamoRIO-Windows-10.0.0.zip"
    $dynamorioZip = "$env:TEMP\dynamorio.zip"

    Invoke-WebRequest -Uri $dynamorioUrl -OutFile $dynamorioZip
    Expand-Archive -Path $dynamorioZip -DestinationPath "C:\tools" -Force
    Rename-Item "C:\tools\DynamoRIO-Windows-10.0.0" $dynamorioPath -ErrorAction SilentlyContinue
    Remove-Item $dynamorioZip

    Write-Host "[+] DynamoRIO installed to $dynamorioPath" -ForegroundColor Green
} else {
    Write-Host "[+] DynamoRIO already installed" -ForegroundColor Green
}

# Refresh environment variables
$env:Path = [System.Environment]::GetEnvironmentVariable("Path","Machine") + ";" + [System.Environment]::GetEnvironmentVariable("Path","User")

# Create Python virtual environment
Write-Host ""
Write-Host "Setting up Python virtual environment..." -ForegroundColor Yellow
$venvPath = "$env:USERPROFILE\.driller-venv"

if (!(Test-Path $venvPath)) {
    python -m venv $venvPath
    Write-Host "[+] Virtual environment created at $venvPath" -ForegroundColor Green
} else {
    Write-Host "[!] Virtual environment already exists" -ForegroundColor Yellow
}

# Activate virtual environment
Write-Host "Activating virtual environment..." -ForegroundColor Yellow
& "$venvPath\Scripts\Activate.ps1"

# Upgrade pip
Write-Host ""
Write-Host "Upgrading pip..." -ForegroundColor Yellow
python -m pip install --upgrade pip setuptools wheel

# Install angr (this may take a while)
Write-Host ""
Write-Host "Installing angr (symbolic execution engine)..." -ForegroundColor Yellow
Write-Host "This may take 10-15 minutes..." -ForegroundColor Yellow
pip install angr cle archinfo

# Install tracer
Write-Host ""
Write-Host "Installing tracer..." -ForegroundColor Yellow
pip install git+https://github.com/angr/tracer.git#egg=tracer

# Install fuzzer
Write-Host ""
Write-Host "Installing fuzzer..." -ForegroundColor Yellow
pip install git+https://github.com/shellphish/fuzzer.git#egg=fuzzer

# Install other dependencies
Write-Host ""
Write-Host "Installing additional dependencies..." -ForegroundColor Yellow
pip install redis celery dpkt termcolor colorama

# Install Windows-specific tools
Write-Host ""
Write-Host "Installing Windows-specific analysis tools..." -ForegroundColor Yellow
pip install pefile pywin32 wmi psutil

# Install driller
Write-Host ""
Write-Host "Installing driller..." -ForegroundColor Yellow
$scriptPath = Split-Path -Parent $MyInvocation.MyCommand.Path
Push-Location $scriptPath
pip install -e .
Pop-Location

# Configure Redis service
Write-Host ""
Write-Host "Configuring Redis..." -ForegroundColor Yellow
try {
    Start-Service Redis
    Set-Service -Name Redis -StartupType Automatic
    Write-Host "[+] Redis service started" -ForegroundColor Green
} catch {
    Write-Host "[!] Could not start Redis service (this is optional)" -ForegroundColor Yellow
}

# Add tools to PATH
Write-Host ""
Write-Host "Configuring environment variables..." -ForegroundColor Yellow

$pathsToAdd = @(
    "$winaflPath\build\bin\Release",
    "$dynamorioPath\bin64"
)

foreach ($pathToAdd in $pathsToAdd) {
    if (Test-Path $pathToAdd) {
        $currentPath = [Environment]::GetEnvironmentVariable("Path", "User")
        if ($currentPath -notlike "*$pathToAdd*") {
            [Environment]::SetEnvironmentVariable("Path", "$currentPath;$pathToAdd", "User")
            Write-Host "[+] Added $pathToAdd to PATH" -ForegroundColor Green
        }
    }
}

# Create configuration file
Write-Host ""
Write-Host "Creating configuration file..." -ForegroundColor Yellow

$configContent = @"
# Driller Windows Configuration

WINAFL_PATH=$winaflPath
DYNAMORIO_PATH=$dynamorioPath
VENV_PATH=$venvPath

# DynamoRIO client
DYNAMORIO_CLIENT=$dynamorioPath\bin64\drrun.exe

# WinAFL fuzzer
WINAFL_FUZZER=$winaflPath\build\bin\Release\afl-fuzz.exe
WINAFL_SHOWMAP=$winaflPath\build\bin\Release\afl-showmap.exe

# Python
PYTHON_EXE=$venvPath\Scripts\python.exe
"@

$configContent | Out-File -FilePath "$scriptPath\windows_config.env" -Encoding UTF8

Write-Host ""
Write-Host "==========================================" -ForegroundColor Green
Write-Host "Installation Complete!" -ForegroundColor Green
Write-Host "==========================================" -ForegroundColor Green
Write-Host ""
Write-Host "Next steps:" -ForegroundColor Cyan
Write-Host "1. Open a NEW PowerShell window (to load updated PATH)" -ForegroundColor White
Write-Host "2. Activate the virtual environment:" -ForegroundColor White
Write-Host "   $venvPath\Scripts\Activate.ps1" -ForegroundColor Yellow
Write-Host ""
Write-Host "3. Test the installation:" -ForegroundColor White
Write-Host "   python -c `"import driller; print(driller.__file__)`"" -ForegroundColor Yellow
Write-Host ""
Write-Host "4. Use the cross-platform vulnerability finder:" -ForegroundColor White
Write-Host "   python windows_vulnerability_finder.py <target.exe>" -ForegroundColor Yellow
Write-Host ""
Write-Host "Important Notes:" -ForegroundColor Cyan
Write-Host "  - WinAFL installed to: $winaflPath" -ForegroundColor White
Write-Host "  - DynamoRIO installed to: $dynamorioPath" -ForegroundColor White
Write-Host "  - Configuration saved to: $scriptPath\windows_config.env" -ForegroundColor White
Write-Host ""
Write-Host "Security Research Reminder:" -ForegroundColor Yellow
Write-Host "  - Only test software you own or have permission to test" -ForegroundColor White
Write-Host "  - Report vulnerabilities responsibly:" -ForegroundColor White
Write-Host "    * Microsoft: https://msrc.microsoft.com/report" -ForegroundColor White
Write-Host "    * Google: https://bughunters.google.com" -ForegroundColor White
Write-Host "    * Apple: https://support.apple.com/en-us/HT201220" -ForegroundColor White
Write-Host ""
Write-Host "Documentation: See CROSSPLATFORM_SECURITY_RESEARCH.md" -ForegroundColor Cyan
Write-Host ""
