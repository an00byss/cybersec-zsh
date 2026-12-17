#!/bin/bash
# ================================================================
# CYBERSEC ZSH THEME INSTALLER
# ================================================================

set -euo pipefail

echo "================================================"
echo "  CyberSec ZSH Theme Installation"
echo "================================================"
echo ""

# ---------------------------------------------------------------
# Prerequisites
# ---------------------------------------------------------------
if ! command -v zsh &> /dev/null; then
    echo "[!] ERROR: zsh is not installed."
    echo "    Install it first, e.g.: sudo apt install zsh"
    exit 1
fi

# Resolve the repo directory (where this script lives)
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Configuration
INSTALL_DIR="$HOME/.zsh/cybersec"
THEME_DIR="$INSTALL_DIR/themes"
PLUGIN_DIR="$INSTALL_DIR/plugins"
LOG_DIR="$HOME/.zsh_logs"

# Create directories
echo "[+] Creating directory structure..."
mkdir -p "$THEME_DIR"
mkdir -p "$PLUGIN_DIR/core"
mkdir -p "$PLUGIN_DIR/custom"
mkdir -p "$PLUGIN_DIR/security"
mkdir -p "$LOG_DIR"

# Set secure permissions
chmod 700 "$INSTALL_DIR"
chmod 700 "$LOG_DIR"

echo "[+] Directories created:"
echo "    Theme: $THEME_DIR"
echo "    Plugins: $PLUGIN_DIR"
echo "    Logs: $LOG_DIR"
echo ""

# ---------------------------------------------------------------
# Install theme and plugins from this repo
# ---------------------------------------------------------------
echo "[+] Installing theme and plugins..."
install -m 600 "$SCRIPT_DIR/themes/cybersec.zsh-theme" "$THEME_DIR/cybersec.zsh-theme"
install -m 600 "$SCRIPT_DIR"/plugins/core/*.zsh "$PLUGIN_DIR/core/"
if compgen -G "$SCRIPT_DIR/plugins/custom/*.zsh" > /dev/null; then
    install -m 600 "$SCRIPT_DIR"/plugins/custom/*.zsh "$PLUGIN_DIR/custom/"
fi
echo "    Theme:   $THEME_DIR/cybersec.zsh-theme"
echo "    Plugins: $PLUGIN_DIR/core/, $PLUGIN_DIR/custom/"
echo ""

# Backup existing .zshrc
if [[ -f "$HOME/.zshrc" ]]; then
    echo "[+] Backing up existing .zshrc..."
    cp "$HOME/.zshrc" "$HOME/.zshrc.backup.$(date +%Y%m%d_%H%M%S)"
fi

# ---------------------------------------------------------------
# Add configuration to .zshrc (idempotent)
# ---------------------------------------------------------------
ZSHRC_MARKER="CYBERSEC ZSH THEME CONFIGURATION"

if [[ -f "$HOME/.zshrc" ]] && grep -q "$ZSHRC_MARKER" "$HOME/.zshrc"; then
    echo "[+] .zshrc already configured (marker found) - skipping append"
else
    echo "[+] Configuring .zshrc..."
    cat >> "$HOME/.zshrc" << 'EOF'

# ================================================================
# CYBERSEC ZSH THEME CONFIGURATION
# ================================================================

# Theme location
export ZSH_CUSTOM="$HOME/.zsh/cybersec"

# Logging configuration
export CYBERSEC_LOG_DIR="$HOME/.zsh_logs"
export CYBERSEC_LOGGING_ENABLED=true

# Load theme
source "$ZSH_CUSTOM/themes/cybersec.zsh-theme"

# ================================================================
EOF
fi

echo ""
echo "[+] Installation complete!"
echo ""
echo "================================================"
echo "  Next Steps:"
echo "================================================"
echo "1. Restart your terminal or run: source ~/.zshrc"
echo "2. Check logs in: $LOG_DIR"
if [[ "$SHELL" != */zsh ]]; then
    echo ""
    echo "NOTE: your login shell is '$SHELL', not zsh."
    echo "      To make zsh your default shell, run:"
    echo "        chsh -s $(command -v zsh)"
fi
echo ""
echo "================================================"
