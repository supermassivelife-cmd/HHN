#!/bin/bash
set -euo pipefail

# HHN Installer
# Usage: curl -fsSL https://example.com/install.sh | bash
#
# Environment variables:
#   HHN_INSTALL_DIR  - Installation directory (default: ~/.local/bin)
#   HHN_VERSION      - Specific version to install (default: latest)

VERSION="${HHN_VERSION:-latest}"
INSTALL_DIR="${HHN_INSTALL_DIR:-$HOME/.local/bin}"
REPO="supermassivelife-cmd/HHN"
BINARY_NAME="hhn"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

info() {
    echo -e "${BLUE}==>${NC} $1"
}

success() {
    echo -e "${GREEN}==>${NC} $1"
}

warn() {
    echo -e "${YELLOW}Warning:${NC} $1"
}

error() {
    echo -e "${RED}Error:${NC} $1" >&2
    exit 1
}

# Detect OS
detect_os() {
    local os
    os="$(uname -s)"
    case "$os" in
        Linux*)  echo "linux" ;;
        Darwin*) echo "darwin" ;;
        MINGW*|MSYS*|CYGWIN*) echo "windows" ;;
        *)       error "Unsupported operating system: $os" ;;
    esac
}

# Detect architecture
detect_arch() {
    local arch
    arch="$(uname -m)"
    case "$arch" in
        x86_64|amd64)  echo "amd64" ;;
        aarch64|arm64) echo "arm64" ;;
        armv7l)        echo "armv7" ;;
        i386|i686)     echo "386" ;;
        *)             error "Unsupported architecture: $arch" ;;
    esac
}

# Check for required commands
check_dependencies() {
    local missing=()

    for cmd in curl tar; do
        if ! command -v "$cmd" &> /dev/null; then
            missing+=("$cmd")
        fi
    done

    if [ ${#missing[@]} -ne 0 ]; then
        error "Missing required dependencies: ${missing[*]}"
    fi
}

# Get the latest version from GitHub releases
get_latest_version() {
    local latest
    latest=$(curl -fsSL "https://api.github.com/repos/${REPO}/releases/latest" 2>/dev/null |
             grep '"tag_name"' |
             sed -E 's/.*"([^"]+)".*/\1/')

    if [ -z "$latest" ]; then
        error "Failed to fetch latest version. Check your internet connection."
    fi

    echo "$latest"
}

# Download and install the binary
install_binary() {
    local os="$1"
    local arch="$2"
    local version="$3"

    # Remove 'v' prefix if present for filename
    local version_num="${version#v}"

    local filename="${BINARY_NAME}_${version_num}_${os}_${arch}.tar.gz"
    local download_url="https://github.com/${REPO}/releases/download/${version}/${filename}"

    info "Downloading ${BINARY_NAME} ${version} for ${os}/${arch}..."

    # Create temp directory
    local tmp_dir
    tmp_dir=$(mktemp -d)
    trap "rm -rf '$tmp_dir'" EXIT

    # Download archive
    if ! curl -fsSL "$download_url" -o "${tmp_dir}/${filename}"; then
        error "Failed to download from: ${download_url}"
    fi

    # Extract archive
    info "Extracting archive..."
    tar -xzf "${tmp_dir}/${filename}" -C "$tmp_dir"

    # Create install directory if it doesn't exist
    mkdir -p "$INSTALL_DIR"

    # Install binary
    info "Installing to ${INSTALL_DIR}/${BINARY_NAME}..."
    mv "${tmp_dir}/${BINARY_NAME}" "${INSTALL_DIR}/${BINARY_NAME}"
    chmod +x "${INSTALL_DIR}/${BINARY_NAME}"
}

# Add to PATH if needed
setup_path() {
    if [[ ":$PATH:" != *":$INSTALL_DIR:"* ]]; then
        warn "${INSTALL_DIR} is not in your PATH"

        local shell_name
        shell_name=$(basename "$SHELL")
        local rc_file=""

        case "$shell_name" in
            bash)
                if [ -f "$HOME/.bashrc" ]; then
                    rc_file="$HOME/.bashrc"
                elif [ -f "$HOME/.bash_profile" ]; then
                    rc_file="$HOME/.bash_profile"
                fi
                ;;
            zsh)
                rc_file="$HOME/.zshrc"
                ;;
            fish)
                rc_file="$HOME/.config/fish/config.fish"
                ;;
        esac

        if [ -n "$rc_file" ]; then
            echo ""
            echo "Add the following to your ${rc_file}:"
            echo ""
            if [ "$shell_name" = "fish" ]; then
                echo "  set -gx PATH \$PATH ${INSTALL_DIR}"
            else
                echo "  export PATH=\"\$PATH:${INSTALL_DIR}\""
            fi
            echo ""
            echo "Then restart your shell or run:"
            echo "  source ${rc_file}"
        fi
    fi
}

# Main installation flow
main() {
    echo ""
    echo "  _   _ _   _ _   _ "
    echo " | | | | | | | \\ | |"
    echo " | |_| | |_| |  \\| |"
    echo " |  _  |  _  | |\\  |"
    echo " |_| |_|_| |_|_| \\_|"
    echo ""
    echo " Installer"
    echo ""

    check_dependencies

    local os arch
    os=$(detect_os)
    arch=$(detect_arch)

    info "Detected platform: ${os}/${arch}"

    if [ "$VERSION" = "latest" ]; then
        VERSION=$(get_latest_version)
    fi

    info "Installing version: ${VERSION}"

    install_binary "$os" "$arch" "$VERSION"

    success "Successfully installed ${BINARY_NAME} to ${INSTALL_DIR}/${BINARY_NAME}"

    setup_path

    echo ""
    success "Installation complete! Run '${BINARY_NAME} --help' to get started."
    echo ""
}

main "$@"
