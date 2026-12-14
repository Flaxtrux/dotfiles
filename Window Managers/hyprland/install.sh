#!/usr/bin/env bash
# ---------------------------------------------------------------
# Auto-installer for this Hyprland setup (Arch + Fedora)
# Usage: ./install.sh [--skip-deps] [--help]
# ---------------------------------------------------------------
set -euo pipefail

SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
BACKUP_ROOT="${XDG_DATA_HOME:-$HOME/.local/share}/wm-dotfiles-backups"
STAMP="$(date +%Y%m%d-%H%M%S)"
SKIP_DEPS=0

log()  { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[!]\033[0m %s\n' "$*"; }
die()  { printf '\033[1;31m[x]\033[0m %s\n' "$*" >&2; exit 1; }

usage() {
    cat <<EOF
Install the Hyprland dotfiles in this folder.

Options:
  --skip-deps   Don't install packages (only copy configs/scripts)
  --help, -h    Show this help

Distros: Arch (and derivatives) and Fedora. Other distros can use
--skip-deps to only install the config files.
EOF
}

for arg in "$@"; do
    case "$arg" in
        --skip-deps) SKIP_DEPS=1 ;;
        --help|-h)   usage; exit 0 ;;
        *) die "Unknown option: $arg (try --help)" ;;
    esac
done

# ---------------------------------------------------------------
# Distro detection
# ---------------------------------------------------------------
detect_distro() {
    [[ -r /etc/os-release ]] || { echo unknown; return; }
    # shellcheck disable=SC1091
    . /etc/os-release
    local ids=" ${ID:-} ${ID_LIKE:-} "
    if [[ "$ids" == *" arch "* || "$ids" == *" manjaro "* || "$ids" == *" endeavouros "* ]]; then
        echo arch
    elif [[ "$ids" == *" fedora "* || "$ids" == *" rhel "* ]]; then
        echo fedora
    else
        echo unknown
    fi
}

PKG="$(detect_distro)"

ARCH_PKGS=(
    hyprland hyprlock hypridle hyprsunset
    waybar mako fuzzel kitty cliphist swaybg
    grim slurp wl-clipboard playerctl pavucontrol btop
    ddcutil blueman network-manager-applet hyprpolkitagent
    xdg-desktop-portal-hyprland xdg-desktop-portal-gtk
    gvfs neovim firefox ttf-jetbrains-mono-nerd
)

FEDORA_PKGS=(
    hyprland hyprlock hypridle hyprsunset
    waybar mako fuzzel kitty cliphist swaybg
    grim slurp wl-clipboard playerctl pavucontrol btop
    ddcutil blueman network-manager-applet hyprpolkitagent
    xdg-desktop-portal-hyprland xdg-desktop-portal-gtk
    gvfs neovim firefox curl unzip
)

# ---------------------------------------------------------------
# Packages
# ---------------------------------------------------------------
install_arch() {
    log "Installing packages with pacman"
    sudo pacman -S --needed --noconfirm "${ARCH_PKGS[@]}"
}

install_fedora() {
    log "Installing packages with dnf"
    if ! sudo dnf install -y "${FEDORA_PKGS[@]}"; then
        warn "Install failed, enabling the solopasha/hyprland COPR and retrying"
        sudo dnf copr enable -y solopasha/hyprland
        sudo dnf install -y "${FEDORA_PKGS[@]}"
    fi
}

install_font_fedora() {
    command -v fc-list >/dev/null 2>&1 || return 0
    if ! fc-list | grep -qi 'JetBrainsMono Nerd'; then
        log "Installing JetBrainsMono Nerd Font"
        local dir="$HOME/.local/share/fonts"
        mkdir -p "$dir"
        (
            cd "$dir"
            curl -LO https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.zip
            unzip -o JetBrainsMono.zip
            fc-cache -fv >/dev/null
        )
    fi
}

install_deps() {
    case "$PKG" in
        arch)   install_arch ;;
        fedora) install_fedora; install_font_fedora ;;
        *)      warn "Unknown distro; skipping packages (use --skip-deps to silence)" ;;
    esac
}

# ---------------------------------------------------------------
# File helpers
# ---------------------------------------------------------------
backup_file() {
    local dest="$1"
    [[ -e "$dest" || -L "$dest" ]] || return 0
    local saved="$BACKUP_ROOT/$STAMP$dest"
    mkdir -p "$(dirname "$saved")"
    cp -a "$dest" "$saved"
}

install_file() {
    local src="$1" dest="$2" mode="${3:-644}"
    [[ -f "$src" ]] || die "Missing source file: $src"
    backup_file "$dest"
    install -Dm"$mode" "$src" "$dest"
}

# ---------------------------------------------------------------
# Main
# ---------------------------------------------------------------
[[ $SKIP_DEPS -eq 1 ]] || install_deps

log "Installing Hyprland configs"
install_file "$SCRIPT_DIR/hyprland.lua"  "$HOME/.config/hypr/hyprland.lua"
install_file "$SCRIPT_DIR/hypridle.conf" "$HOME/.config/hypr/hypridle.conf"
install_file "$SCRIPT_DIR/hyprlock.conf" "$HOME/.config/hypr/hyprlock.conf"

log "Installing Waybar config"
install_file "$SCRIPT_DIR/config.jsonc" "$HOME/.config/waybar/config.jsonc"
install_file "$SCRIPT_DIR/style.css"    "$HOME/.config/waybar/style.css"

log "Installing terminal / notifications / launcher"
install_file "$SCRIPT_DIR/kitty.conf"  "$HOME/.config/kitty/kitty.conf"
install_file "$SCRIPT_DIR/mako-config" "$HOME/.config/mako/config"
install_file "$SCRIPT_DIR/fuzzel.ini"  "$HOME/.config/fuzzel/fuzzel.ini"

log "Installing helper scripts"
install_file "$SCRIPT_DIR/power-menu" "$HOME/.local/bin/power-menu" 755
install_file "$SCRIPT_DIR/osd-volume" "$HOME/.local/bin/osd-volume" 755

# Fedora ships the polkit agent in /usr/libexec, Arch in /usr/lib/<name>/.
POLKIT_BIN=""
for p in /usr/libexec/hyprpolkitagent /usr/lib/hyprpolkitagent/hyprpolkitagent; do
    [[ -x "$p" ]] && { POLKIT_BIN="$p"; break; }
done
[[ -z "$POLKIT_BIN" ]] && POLKIT_BIN="$(command -v hyprpolkitagent || true)"
if [[ -n "$POLKIT_BIN" ]]; then
    sed -i "s|/usr/libexec/hyprpolkitagent|$POLKIT_BIN|" "$HOME/.config/hypr/hyprland.lua"
else
    warn "hyprpolkitagent not found; check the polkit autostart in hyprland.lua"
fi

# ---------------------------------------------------------------
# System tweaks
# ---------------------------------------------------------------
if command -v systemctl >/dev/null 2>&1; then
    log "Applying system tweaks (i2c for ddcutil, power button, dark GTK)"
    sudo modprobe i2c-dev 2>/dev/null || true
    echo i2c-dev | sudo tee /etc/modules-load.d/i2c-dev.conf >/dev/null
    sudo groupadd -r i2c 2>/dev/null || true
    sudo usermod -aG i2c "$USER"

    sudo mkdir -p /etc/systemd/logind.conf.d
    printf '[Login]\nHandlePowerKey=ignore\n' \
        | sudo tee /etc/systemd/logind.conf.d/50-power-button.conf >/dev/null
    sudo systemctl kill -s HUP systemd-logind 2>/dev/null || true

    if command -v gsettings >/dev/null 2>&1; then
        gsettings set org.gnome.desktop.interface color-scheme prefer-dark 2>/dev/null || true
    fi
fi

# ---------------------------------------------------------------
# Apply to the running session, if any
# ---------------------------------------------------------------
if [[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]]; then
    log "Reloading Hyprland / Waybar / Mako"
    hyprctl reload >/dev/null 2>&1 || true
    if pgrep -x waybar >/dev/null 2>&1; then
        pkill -x waybar || true
        (waybar >/dev/null 2>&1 &)
    fi
    if pgrep -x mako >/dev/null 2>&1; then
        makoctl reload >/dev/null 2>&1 || true
    fi
fi

log "Done. Backups (if any) are in: $BACKUP_ROOT/$STAMP"
cat <<EOF

Next steps:
  1. Edit ~/.config/hypr/hyprland.lua:
       - hl.monitor({...})          -> your output/resolution
       - swaybg wallpaper path      -> an existing image
       - local fileManager          -> your file manager
  2. Make sure ~/.local/bin is in your PATH.
  3. Log out and pick "Hyprland" in your display manager.
  4. i2c group changes need a full re-login before ddcutil brightness works.
EOF
