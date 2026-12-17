# Cyber ZSH Theme

## Requirements
*   **zsh** (5.x recommended)
*   Optional: **[antigen](https://github.com/zsh-users/antigen)** + **oh-my-zsh** (only used by the example `.zshrc`; the theme itself has no dependency on them)
*   Optional: a **Nerd Font** / Unicode-capable terminal font for the status glyphs (set `CYBERSEC_ASCII_ONLY=true` to fall back to plain ASCII)

## Installation
```sh
git clone <this-repo>
cd cybersec-zsh
./install-cybersec-theme.sh
```
The installer:
1. Creates `~/.zsh/cybersec/{themes,plugins}` and `~/.zsh_logs` (mode `700`).
2. Copies the theme and plugins into `~/.zsh/cybersec`.
3. Backs up your `~/.zshrc` and appends a loader block (idempotent — re-running will not duplicate it).

Then restart your terminal or run `source ~/.zshrc`. To make zsh your login shell: `chsh -s $(command -v zsh)`.

## Configuration
Set these in `~/.zshrc` **before** the theme is sourced:

| Variable | Default | Effect |
|---|---|---|
| `ZSH_CUSTOM` | `$HOME/.zsh/cybersec` | Theme/plugin install location |
| `CYBERSEC_LOG_DIR` | `$HOME/.zsh_logs` | Command/audit/error log directory |
| `CYBERSEC_LOGGING_ENABLED` | `true` | Enable command logging (honored, never clobbered) |
| `CYBERSEC_ASCII_ONLY` | — | Use `[L]`/`[U]`-style ASCII symbols instead of Unicode glyphs |
| `CYBERSEC_COMPACT_MODE` | — | Single-line prompt |
| `CYBERSEC_TWOLINES` | — | Two-line prompt (default is three-line) |
| `CYBERSEC_FIX_KEYBINDINGS` | `true` | Enhanced line-editing keybindings; set `false` to opt out |

Prompt mode can also be switched at runtime: `cybersec_prompt_mode compact|two|full`.

## Uninstall
1. Remove the `CYBERSEC ZSH THEME CONFIGURATION` block from `~/.zshrc` (backups were saved as `~/.zshrc.backup.*`).
2. Delete the install and log directories: `rm -rf ~/.zsh/cybersec ~/.zsh_logs`.

## Features Summary:
*   **Security Indicators:** Tracks privilege levels (Root/User) and detects connection type (SSH vs. Local).
*   **Safety Features:** Includes best-effort detection warnings for dangerous commands and displays real-time security status indicators. *Note: pattern-based dangerous-command detection is a tripwire, not a security boundary — determined users can construct commands that evade it.*
*   **Visual Warnings:** Provides visual alerts for root access usage.

## Logging Capabilities:
*   **Auditing:** Logs every command executed with timestamps.
*   **Full Audit Trail:** Records detailed information including user, host, PID, the command run, and exit code.
*   **Logging Management:** Maintains separate error logs and audit logs.
*   **Maintenance:** Features automatic log rotation and compression utilities.
*   **Utility:** Includes search functions for reviewing logged history and supports automated history backups.

## History Management:
*   **Detail Tracking:** Stores timestamps for every command executed.
*   **Capacity:** Supports a large command history capacity (e.g., 1,000,000 commands).
*   **Backup:** Implements automatic daily backups of the command history.
*   **Analysis:** Provides statistics and analysis tools for usage patterns.
*   **Maintenance:** Includes utilities for sanitizing historical data and generating timeline views.

## Plugin Support:
*   **Architecture:** Uses a modular plugin architecture for extensibility.
*   **Organization:** Maintains clearly organized directories (core/custom/security) for plugins.
*   **Loading System:** Features an easy-to-use plugin loading system.
*   **Design:** Designed to be highly extensible and maintainable.

## User Interface:
*   **Status Display:** Provides color-coded security status indicators.
*   **Performance:** Tracks command execution time.
*   **Feedback:** Displays clear success or failure indicators for commands.
*   **Integration:** Integrates Git branch and status information into the prompt.
*   **Context:** Always displays the current working directory location.
