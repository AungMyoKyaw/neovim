#!/usr/bin/env bash
#
# Neovim build and install script for macOS
# This script installs dependencies, builds, and installs Neovim from source.
#
# Usage: ./build_and_install_neovim.sh
#
# Requirements:
#   - macOS operating system
#   - Internet connection for downloading dependencies
#
# Exit codes:
#   0 - Success
#   1 - General error
#   2 - Missing dependency

set -euo pipefail

# Colors for output
readonly GREEN='\033[0;32m'
readonly RED='\033[0;31m'
readonly RESET='\033[0m'

info() {
  echo -e "${GREEN}==> $1${RESET}"
}

error() {
  echo -e "${RED}ERROR: $1${RESET}" >&2
}

die() {
  error "$1"
  exit "${2:-1}"
}

# Cleanup function for traps
cleanup() {
  local exit_code=$?
  if [[ $exit_code -ne 0 ]]; then
    error "Script failed with exit code $exit_code"
  fi
  exit $exit_code
}

trap cleanup EXIT

# Check operating system
if [[ "$(uname -s)" != "Darwin" ]]; then
  die "This script is designed for macOS only. For other systems, see BUILD.md"
fi

info "Checking for Xcode Command Line Tools..."
if ! xcode-select -p &>/dev/null; then
  info "Installing Xcode Command Line Tools..."
  xcode-select --install
  die "Xcode Command Line Tools installation started. Please run this script again after installation completes." 0
else
  info "Xcode Command Line Tools already installed."
fi

info "Checking for Homebrew..."
if ! command -v brew &>/dev/null; then
  info "Installing Homebrew..."
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

  # Add Homebrew to PATH for Apple Silicon Macs
  if [[ -f /opt/homebrew/bin/brew ]] && ! command -v brew &>/dev/null; then
    eval "$(/opt/homebrew/bin/brew shellenv)"
  fi
else
  info "Homebrew already installed."
fi

info "Installing build dependencies (cmake, ninja, gettext, curl, luarocks)..."
brew install cmake ninja gettext curl luarocks

info "Building Neovim..."
if ! make CMAKE_BUILD_TYPE=RelWithDebInfo; then
  die "Build failed. Check the error messages above."
fi

info "Installing Neovim (may require sudo)..."
if ! sudo make install; then
  die "Installation failed. You may need to check permissions."
fi

info "Checking if Neovim is in PATH..."
if command -v nvim &>/dev/null; then
  info "Neovim installed successfully: $(nvim --version | head -n 1)"
else
  error "Neovim binary not found in PATH. You may need to add it manually."

  # Determine the correct PATH based on architecture
  local bin_path="/usr/local/bin"
  if [[ "$(uname -m)" == "arm64" ]]; then
    bin_path="/opt/homebrew/bin"
  fi

  echo "export PATH=\"${bin_path}:\$PATH\"" >> ~/.zshrc
  info "Added ${bin_path} to PATH in ~/.zshrc. Please restart your terminal."
fi

info "Done!"
