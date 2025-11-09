#!/bin/bash
#
# Driller Setup Script for macOS
# This script sets up driller for vulnerability research on macOS
#
# Usage: ./setup_macos.sh
#
# Requirements: macOS 10.15+ (Catalina or later)
#

set -e  # Exit on error

echo "=========================================="
echo "Driller Setup for macOS"
echo "=========================================="
echo ""

# Color output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Check if running on macOS
if [[ "$OSTYPE" != "darwin"* ]]; then
    echo -e "${RED}Error: This script is designed for macOS only${NC}"
    exit 1
fi

echo -e "${GREEN}✓ Detected macOS${NC}"

# Check for Homebrew
echo ""
echo "Checking for Homebrew..."
if ! command -v brew &> /dev/null; then
    echo -e "${YELLOW}Homebrew not found. Installing Homebrew...${NC}"
    /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
else
    echo -e "${GREEN}✓ Homebrew is installed${NC}"
fi

# Update Homebrew
echo ""
echo "Updating Homebrew..."
brew update

# Install system dependencies
echo ""
echo "Installing system dependencies..."
brew install python3 redis cmake libffi libxml2 libxslt wget git

# Install AFL++
echo ""
echo "Installing AFL++ (modern AFL fork with macOS support)..."
if ! command -v afl-fuzz &> /dev/null; then
    brew install afl++
    echo -e "${GREEN}✓ AFL++ installed${NC}"
else
    echo -e "${GREEN}✓ AFL++ already installed${NC}"
fi

# Install QEMU (needed for angr's tracer)
echo ""
echo "Installing QEMU..."
brew install qemu

# Create Python virtual environment
echo ""
echo "Setting up Python virtual environment..."
VENV_DIR="$HOME/.driller-venv"
if [ ! -d "$VENV_DIR" ]; then
    python3 -m venv "$VENV_DIR"
    echo -e "${GREEN}✓ Virtual environment created at $VENV_DIR${NC}"
else
    echo -e "${YELLOW}Virtual environment already exists${NC}"
fi

# Activate virtual environment
source "$VENV_DIR/bin/activate"

# Upgrade pip
echo ""
echo "Upgrading pip..."
pip install --upgrade pip setuptools wheel

# Install angr and dependencies
echo ""
echo "Installing angr (symbolic execution engine)..."
echo "This may take several minutes..."
pip install angr cle archinfo

# Install tracer from GitHub
echo ""
echo "Installing tracer from GitHub..."
pip install git+https://github.com/angr/tracer.git#egg=tracer

# Install fuzzer from GitHub
echo ""
echo "Installing fuzzer from GitHub..."
pip install git+https://github.com/shellphish/fuzzer.git#egg=fuzzer

# Install other dependencies
echo ""
echo "Installing additional dependencies..."
pip install redis celery dpkt termcolor

# Install driller
echo ""
echo "Installing driller..."
SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
cd "$SCRIPT_DIR"
pip install -e .

# Start Redis (optional)
echo ""
echo "Setting up Redis..."
brew services start redis

echo ""
echo "=========================================="
echo -e "${GREEN}Installation Complete!${NC}"
echo "=========================================="
echo ""
echo "Next steps:"
echo "1. Activate the virtual environment:"
echo "   source $VENV_DIR/bin/activate"
echo ""
echo "2. Test the installation:"
echo "   python -c 'import driller; print(driller.__file__)'"
echo ""
echo "3. Use the example scripts in the repository"
echo ""
echo "Notes for macOS binary analysis:"
echo "  - Driller was designed for DECREE/ELF binaries"
echo "  - macOS uses Mach-O format, which angr supports"
echo "  - Some features may have limited functionality"
echo "  - For best results, use on x86_64 binaries"
echo ""
echo -e "${YELLOW}Security Research Reminder:${NC}"
echo "  - Only test binaries you own or have permission to test"
echo "  - Report vulnerabilities responsibly to Apple Security"
echo "  - See: https://support.apple.com/en-us/HT201220"
echo ""
