#!/usr/bin/env bash
set -e

INSTALL_ZED=true
INSTALL_NVIM=true

for arg in "$@"; do
    case "$arg" in
        --zed-only)
            INSTALL_NVIM=false
            ;;
        --nvim-only)
            INSTALL_ZED=false
            ;;
        -h|--help)
            echo "Usage: $0 [--zed-only | --nvim-only]"
            exit 0
            ;;
        *)
            echo "Unknown option: $arg" >&2
            echo "Usage: $0 [--zed-only | --nvim-only]" >&2
            exit 1
            ;;
    esac
done

echo "============================================"
echo "   Installing Zed & Neovim Config (Linux)   "
echo "============================================"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if [ "$INSTALL_ZED" = true ]; then
    # 1. Detect Zed config directory
    if [ "$(uname)" = "Darwin" ]; then
        ZED_CONFIG_DIR="$HOME/Library/Application Support/Zed"
    else
        ZED_CONFIG_DIR="$HOME/.config/zed"
    fi

    mkdir -p "$ZED_CONFIG_DIR"
    mkdir -p "$ZED_CONFIG_DIR/snippets"

    # 2. Backup existing Zed configurations
    if [ -d "$ZED_CONFIG_DIR" ] && [ "$(ls -A "$ZED_CONFIG_DIR" 2>/dev/null)" ]; then
        BACKUP_DIR="$HOME/.config/zed_backup_$(date +%Y%m%d_%H%M%S)"
        echo "[i] Backing up existing Zed config to: $BACKUP_DIR"
        mkdir -p "$BACKUP_DIR"
        cp -r "$ZED_CONFIG_DIR"/* "$BACKUP_DIR/" 2>/dev/null || true
    fi

    # 3. Copy Linux-optimized Zed configurations
    if [ -d "$SCRIPT_DIR/linux" ]; then
        cp "$SCRIPT_DIR/linux/settings.json" "$ZED_CONFIG_DIR/settings.json"
        cp "$SCRIPT_DIR/linux/tasks.json" "$ZED_CONFIG_DIR/tasks.json"
        echo "[+] Installed Linux-optimized settings.json & tasks.json"
    else
        cp "$SCRIPT_DIR/settings.json" "$ZED_CONFIG_DIR/settings.json"
        cp "$SCRIPT_DIR/tasks.json" "$ZED_CONFIG_DIR/tasks.json"
    fi

    # 4. Copy universal keymaps, debug configs & snippets
    cp "$SCRIPT_DIR/keymap.json" "$ZED_CONFIG_DIR/keymap.json"
    cp "$SCRIPT_DIR/debug.json" "$ZED_CONFIG_DIR/debug.json"
    cp -r "$SCRIPT_DIR/snippets/"* "$ZED_CONFIG_DIR/snippets/"
    cp "$SCRIPT_DIR/snippets/shell script.json" "$ZED_CONFIG_DIR/snippets/bash.json"

    # 5. Install the unified code runner (Space r / Ctrl+F5)
    mkdir -p "$ZED_CONFIG_DIR/scripts"
    cp "$SCRIPT_DIR/scripts/run.sh" "$ZED_CONFIG_DIR/scripts/run.sh"
    chmod +x "$ZED_CONFIG_DIR/scripts/run.sh"

    echo "[+] Installed keymap.json (Vim shortcuts: space r = run file, space b = boilerplate)"
    echo "[+] Installed debug.json (DAP debugger)"
    echo "[+] Installed snippets (Java, C++, SQL, Bash)"
    echo "[+] Installed code runner (scripts/run.sh)"
fi

if [ "$INSTALL_NVIM" = true ] && [ -d "$SCRIPT_DIR/nvim" ]; then
    NVIM_BASE_DIR="${XDG_CONFIG_HOME:-$HOME/.config}"
    NVIM_CONFIG_DIR="$NVIM_BASE_DIR/nvim"

    if [ -d "$NVIM_CONFIG_DIR" ] && [ "$(ls -A "$NVIM_CONFIG_DIR" 2>/dev/null)" ]; then
        NVIM_BACKUP_DIR="$NVIM_BASE_DIR/nvim_backup_$(date +%Y%m%d_%H%M%S)"
        echo "[i] Backing up existing Neovim config to: $NVIM_BACKUP_DIR"
        mkdir -p "$NVIM_BACKUP_DIR"
        cp -r "$NVIM_CONFIG_DIR"/* "$NVIM_BACKUP_DIR/" 2>/dev/null || true
    fi

    mkdir -p "$NVIM_CONFIG_DIR"
    cp -r "$SCRIPT_DIR/nvim/"* "$NVIM_CONFIG_DIR/"
    echo "[+] Installed Neovim config to: $NVIM_CONFIG_DIR"
fi

# 6. Check development toolchain
echo ""
echo "[*] Checking development tools:"

if [ "$INSTALL_ZED" = true ]; then
    if command -v g++ >/dev/null 2>&1; then
        echo "  [OK] g++ found: $(g++ --version | head -n1)"
    else
        echo "  [!] g++ missing. Install with: sudo apt install build-essential"
    fi

    if command -v java >/dev/null 2>&1; then
        echo "  [OK] java found: $(java -version 2>&1 | head -n1)"
    else
        echo "  [!] java missing. Install with: sudo apt install openjdk-21-jdk"
    fi

    if command -v python3 >/dev/null 2>&1; then
        echo "  [OK] python3 found: $(python3 --version)"
    else
        echo "  [!] python3 missing. Install with: sudo apt install python3"
    fi
fi

if [ "$INSTALL_NVIM" = true ]; then
    if command -v nvim >/dev/null 2>&1; then
        echo "  [OK] nvim found: $(nvim --version | head -n1)"
    else
        echo "  [!] nvim missing. Install Neovim (>= 0.9) and git for lazy.nvim"
    fi
fi

echo ""
echo "============================================"
echo "   Installation Complete!                   "
echo "============================================"
