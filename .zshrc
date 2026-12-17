# ================================================================
# CYBERSEC ZSH THEME - Example Configuration
# ================================================================
# This file is an EXAMPLE loader. The theme itself lives in
#   themes/cybersec.zsh-theme
# and is the single source of truth. To install, run
#   ./install-cybersec-theme.sh
# Author: An00byss
# Version: 1.2
# ================================================================

# Theme location (change if you installed elsewhere)
export ZSH_CUSTOM="${ZSH_CUSTOM:-$HOME/.zsh/cybersec}"

# Logging configuration (set your own values BEFORE the theme loads)
export CYBERSEC_LOG_DIR="${CYBERSEC_LOG_DIR:-$HOME/.zsh_logs}"
export CYBERSEC_LOGGING_ENABLED="${CYBERSEC_LOGGING_ENABLED:-true}"

# ================================================================
# ANTIGEN (optional plugin manager)
# ================================================================
if [[ -f ~/.antigen/antigen.zsh ]]; then
    source ~/.antigen/antigen.zsh

    antigen use oh-my-zsh
    antigen bundle git
    antigen bundle heroku
    antigen bundle pip
    antigen bundle lein
    antigen bundle command-not-found
    antigen bundle zsh-users/zsh-completions
    antigen bundle zsh-users/zsh-autosuggestions
    antigen bundle colored-man-pages
    antigen bundle tmux-plugins/tmux-copycat
    antigen bundle tmux-plugins/tmux-continuum
    antigen bundle zsh-users/zsh-syntax-highlighting
    antigen apply

    # Syntax highlighting styles (only if the plugin is loaded)
    if (( ${+ZSH_HIGHLIGHT_STYLES} )); then
        ZSH_HIGHLIGHT_STYLES[command]='fg=green,bold'
        ZSH_HIGHLIGHT_STYLES[alias]='fg=cyan,bold'
        ZSH_HIGHLIGHT_STYLES[suffix-alias]='fg=green,bold'
        ZSH_HIGHLIGHT_STYLES[builtin]='fg=green,bold'
    fi
else
    echo "[cybersec] antigen not found at ~/.antigen/antigen.zsh - skipping plugin bundles"
fi

# ================================================================
# LOAD THEME
# ================================================================
if [[ -f "$ZSH_CUSTOM/themes/cybersec.zsh-theme" ]]; then
    source "$ZSH_CUSTOM/themes/cybersec.zsh-theme"
else
    echo "[cybersec] theme not found at $ZSH_CUSTOM/themes/cybersec.zsh-theme"
    echo "[cybersec] run ./install-cybersec-theme.sh to install it"
fi
