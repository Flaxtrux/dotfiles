#!/usr/bin/env bash
# ---------------------------------------------------------------
# Auto-installer for this mangowm setup (Arch only)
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
Install the mangowm dotfiles in this folder.

Options:
  --skip-deps   Don't install packages (only copy configs/scripts)
  --help, -h    Show this help

mangowm (mangowc-git) is Arch-only and comes from the AUR.
On other distros use --skip-deps to install only the config files.
EOF
}

for arg in "$@"; do
    case "$arg" in
        --skip-deps) SKIP_DEPS=1 ;;
        --help|-h)   usage; exit 0 ;;
        *) die "Unknown option: $arg (try --help)" ;;
    esac
done

detect_distro() {
    [[ -r /etc/os-release ]] || { echo unknown; return; }
    # shellcheck disable=SC1091
    . /etc/os-release
    local ids=" ${ID:-} ${ID_LIKE:-} "
    if [[ "$ids" == *" arch "* || "$ids" == *" manjaro "* || "$ids" == *" endeavouros "* ]]; then
        echo arch
    else
        echo other
    fi
}

PKG="$(detect_distro)"

PACMAN_PKGS=(
    emacs-wayland foot wmenu wl-clipboard grim slurp swaybg
    waybar thunar ttf-jetbrains-mono-nerd gnome-themes-extra swaylock
)

AUR_PKGS=(mangowc-git)

aur_helper() {
    command -v yay 2>/dev/null || command -v paru 2>/dev/null || true
}

install_deps() {
    if [[ "$PKG" != arch ]]; then
        die "mangowm is Arch-only (mangowc-git is an AUR package). Rerun with --skip-deps to copy only the configs."
    fi

    local helper
    helper="$(aur_helper)"
    [[ -n "$helper" ]] || die "No AUR helper found. Install yay or paru first, then rerun."

    log "Installing packages with pacman"
    sudo pacman -S --needed --noconfirm "${PACMAN_PKGS[@]}"

    log "Installing ${AUR_PKGS[*]} from the AUR"
    "$helper" -S --needed --noconfirm "${AUR_PKGS[@]}"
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

if [[ "$PKG" != arch ]]; then
    warn "Not an Arch system: installing configs without the mangowc binary."
fi

log "Installing mangowm config"
install_file "$SCRIPT_DIR/config.conf" "$HOME/.config/mango/config.conf"

log "Installing Waybar config"
install_file "$SCRIPT_DIR/config.jsonc" "$HOME/.config/mango/config.jsonc"
install_file "$SCRIPT_DIR/style.css"    "$HOME/.config/mango/style.css"

log "Installing helper scripts"
install_file "$SCRIPT_DIR/rebar.sh"    "$HOME/.config/mango/rebar.sh" 755
install_file "$SCRIPT_DIR/powermenu.sh" "$HOME/.config/mango/powermenu.sh" 755

log "Installing snip to /usr/local/bin (needs sudo)"
sudo install -Dm755 "$SCRIPT_DIR/snip" /usr/local/bin/snip

log "Done. Backups (if any) are in: $BACKUP_ROOT/$STAMP"
cat <<EOF

Next steps:
  1. Edit ~/.config/mango/config.conf:
       - monitorrule   -> your output/resolution (currently Virtual-1 1920x1080)
       - exec-once     -> an existing wallpaper path (currently ~/walls/wall1.png)
  2. Log out and pick "mango" in your display manager.
  3. Test the config first with: mango -p
EOF
