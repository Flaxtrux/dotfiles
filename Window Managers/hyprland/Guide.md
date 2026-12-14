# Hyprland Replication Guide

Personal config for **Hyprland 0.57.2** (Lua config), with an
Omarchy/Ayaka-inspired theme. Written on **Fedora 44**, packaged for **Arch**
too (my usual daily driver).

- Palette: bg `#262626`, surface `#404040`, fg `#e6e6e6`, accent `#e65c5c`
- Monitor reference: `DP-6` 3840x2160@60, scale 1.6 — **change this to match yours**
- Keyboard layout: `es`

---

## Dependencies

### Arch (primary target)
```bash
sudo pacman -S --needed hyprland hyprlock hypridle hyprsunset \
    waybar mako fuzzel kitty cliphist swaybg \
    grim slurp wl-clipboard playerctl pavucontrol btop \
    ddcutil blueman network-manager-applet hyprpolkitagent \
    xdg-desktop-portal-hyprland xdg-desktop-portal-gtk \
    gvfs neovim firefox ttf-jetbrains-mono-nerd
```

> [!note]
> `hyprsunset` and `hyprpolkitagent` live in `extra`; if your mirror doesn't
> have them yet, grab them from the AUR (e.g. `yay -S hyprpolkitagent`).
> Verify the polkit agent binary path with
> `pacman -Ql hyprpolkitagent | grep -E 'bin|lib'` and point the autostart in
> `hyprland.lua` at it (Fedora uses `/usr/libexec/hyprpolkitagent`; Arch
> usually installs `/usr/lib/hyprpolkitagent/hyprpolkitagent`).

### Fedora
Hyprland 0.57+ ships in Fedora 44. If your release doesn't have it, enable the
COPR first:

```bash
sudo dnf copr enable solopasha/hyprland
```

```bash
sudo dnf install hyprland hyprlock hypridle hyprsunset \
    waybar mako fuzzel kitty cliphist swaybg \
    grim slurp wl-clipboard playerctl pavucontrol btop \
    ddcutil blueman network-manager-applet hyprpolkitagent \
    xdg-desktop-portal-hyprland xdg-desktop-portal-gtk \
    gvfs nvim firefox
```

### Nerd Font (icons in Waybar / Kitty)
On Arch, `ttf-jetbrains-mono-nerd` is already in the package list above.
Anywhere else:

```bash
mkdir -p ~/.local/share/fonts && cd ~/.local/share/fonts
curl -LO https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.zip
unzip -o JetBrainsMono.zip && fc-cache -fv
```

---

## Autoinstall

```bash
cd ~/dotfiles/Window\ Managers/hyprland
./install.sh              # packages + configs
./install.sh --skip-deps  # configs/scripts only
```

The script detects Arch vs Fedora, installs the package set above, backs up any
file it replaces under
`~/.local/share/wm-dotfiles-backups/<timestamp>/`, copies every config and
script, fixes the `hyprpolkitagent` path for your distro, applies the system
tweaks below, and reloads Hyprland/Waybar/Mako if a session is running.

It does **not** touch your monitor, wallpaper or file-manager paths — edit those
in `hyprland.lua` afterwards (see next steps printed at the end).

---

## File Structure

```
~/.config/hypr/
├── hyprland.lua        # Main window manager config (Lua)
├── hypridle.conf        # Idle / lock / DPMS timeouts
└── hyprlock.conf        # Lock screen

~/.config/waybar/
├── config.jsonc         # Waybar modules
└── style.css            # Waybar styles (Ayaka palette)

~/.config/kitty/
└── kitty.conf           # Terminal (transparent, Ayaka colors)

~/.config/mako/
└── config               # Notifications (repo: mako-config)

~/.config/fuzzel/
└── fuzzel.ini           # App launcher / clipboard menu

~/.local/bin/
├── power-menu           # Power menu (fuzzel)
└── osd-volume           # Volume OSD via notify-send
```

---

## Configuration

### 1. Hyprland
```bash
mkdir -p ~/.config/hypr
cp ~/dotfiles/Window\ Managers/hyprland/hyprland.lua ~/.config/hypr/hyprland.lua
```

Edit the `hl.monitor({...})` block at the top to match your display, and check
`local fileManager` / wallpaper paths inside the autostart block:

- File manager: `~/.local/bin/folio`
- Wallpaper: `~/Imágenes/Wallpapers/Rafa.png`

> [!note]
> As with mangowm, I like to keep the keybinds readable, so you can symlink it:
> `ln -s ~/.config/hypr/hyprland.lua ~/hyprland.lua`.

### 2. Lock and idle
```bash
cp ~/dotfiles/Window\ Managers/hyprland/hyprlock.conf ~/.config/hypr/hyprlock.conf
cp ~/dotfiles/Window\ Managers/hyprland/hypridle.conf ~/.config/hypr/hypridle.conf
```

`hypridle` locks at 5 min (`loginctl lock-session`) and turns the panel off at
10 min via `hl.dsp.dpms`. Test the lock with `loginctl lock-session`.

### 3. Waybar
```bash
mkdir -p ~/.config/waybar
cp ~/dotfiles/Window\ Managers/hyprland/config.jsonc ~/.config/waybar/config.jsonc
cp ~/dotfiles/Window\ Managers/hyprland/style.css   ~/.config/waybar/style.css
```

Test manually:
```bash
pkill waybar; waybar &
```

### 4. Kitty, Mako, Fuzzel
```bash
mkdir -p ~/.config/kitty ~/.config/mako ~/.config/fuzzel
cp ~/dotfiles/Window\ Managers/hyprland/kitty.conf   ~/.config/kitty/kitty.conf
cp ~/dotfiles/Window\ Managers/hyprland/mako-config  ~/.config/mako/config
cp ~/dotfiles/Window\ Managers/hyprland/fuzzel.ini   ~/.config/fuzzel/fuzzel.ini
makoctl reload
```

### 5. Scripts
```bash
install -Dm755 ~/dotfiles/Window\ Managers/hyprland/power-menu  ~/.local/bin/power-menu
install -Dm755 ~/dotfiles/Window\ Managers/hyprland/osd-volume  ~/.local/bin/osd-volume
```

Make sure `~/.local/bin` is in `PATH`.

### 6. System tweaks
Required by `hyprland.lua`:

**DDC brightness (`ddcutil`)**
```bash
sudo modprobe i2c-dev
echo i2c-dev | sudo tee /etc/modules-load.d/i2c-dev.conf
sudo groupadd -r i2c 2>/dev/null || true   # Arch has no i2c group by default
sudo usermod -aG i2c $USER                 # log out and back in
ddcutil detect
```

**Route the power button to the power menu** (otherwise systemd grabs it)
```bash
sudo mkdir -p /etc/systemd/logind.conf.d
printf "[Login]\nHandlePowerKey=ignore\n" | sudo tee /etc/systemd/logind.conf.d/50-power-button.conf
sudo systemctl kill -s HUP systemd-logind
```

**Dark GTK apps**
```bash
gsettings set org.gnome.desktop.interface color-scheme prefer-dark
```

**Screen sharing** (portal is autostarted by the config)
```bash
systemctl --user status xdg-desktop-portal-hyprland
```

---

## Main Keybinds

| Shortcut | Action |
|----------|--------|
| `SUPER + Enter` | Open kitty |
| `SUPER + Space` | Fuzzel launcher |
| `SUPER + SHIFT + F` | File manager (folio) |
| `SUPER + SHIFT + B` | Firefox |
| `SUPER + N` | nvim in kitty |
| `SUPER + T` | btop in kitty |
| `SUPER + W` | Close window |
| `SUPER + V` | Toggle floating |
| `SUPER + P` | Toggle pseudo-tile |
| `SUPER + J` | Toggle split |
| `SUPER + F` | Toggle fullscreen |
| `SUPER + Arrows` | Move focus |
| `SUPER + SHIFT + Arrows` | Move window |
| `SUPER + ALT + Arrows` | Resize window |
| `SUPER + 1-9 / 0` | Switch workspace |
| `SUPER + SHIFT + 1-9 / 0` | Move window to workspace |
| `SUPER + Tab` / `SHIFT + Tab` | Next / prev workspace |
| `SUPER + S` | Toggle scratchpad |
| `SUPER + ALT + S` | Send window to scratchpad |
| `SUPER + CTRL + V` | Clipboard history (cliphist + fuzzel) |
| `SUPER + CTRL + N` | Night light (hyprsunset) |
| `SUPER + CTRL + L` | Lock session |
| `SUPER + Escape` | Power menu |
| `Print` | Screenshot region → clipboard |
| `SHIFT + Print` | Screenshot screen → clipboard |
| `XF86PowerOff` | Power menu |
| `XF86Audio*` | Volume / mute / media keys |
| `XF86MonBrightness*` | DDC brightness |

## Mouse & Gestures

| Shortcut | Action |
|----------|--------|
| `SUPER + Left click` | Drag window |
| `SUPER + Right click` | Resize window |
| `SUPER + Scroll` | Next / prev workspace |
| 3-finger horizontal swipe | Switch workspace |

---

## Reload everything

```bash
hyprctl reload                         # Hyprland (Lua config)
pkill waybar; waybar &                 # Waybar
makoctl reload                         # Notifications
pkill hypridle; hypridle &             # Idle daemon
```

Restart the whole session: log out from the power menu, or run
`hyprctl dispatch 'hl.dsp.exit()'`.

---

## Notes / Gotchas (Hyprland Lua config)

These caused real problems while setting this up:

- `hyprctl dispatch` takes **Lua expressions**, not the old syntax:
  - Wrong: `hyprctl dispatch dpms off`
  - Right: `hyprctl dispatch 'hl.dsp.dpms({ action = "off" })'`
- Inside a Lua callback use `hl.dispatch(...)` or the dispatcher is a no-op.
- Every `hl.config` group (`general`, `decoration`, `xwayland`, `misc`, ...) must
  be at the same level. Nesting one inside another yields
  `unknown config key 'decoration.xwayland...'`.
- Two `hl.bind` with the same combo both fire. Delete the old bind when
  remapping; there are no duplicate binds in this config (`SUPER+CTRL+L` goes
  through `loginctl lock-session` only, so `hypridle`'s `lock_cmd` handles the
  `pidof` guard).
- If DPMS-off doesn't wake on input, make sure `misc` has
  `key_press_enables_dpms = true` and `mouse_move_enables_dpms = true`.
- Monitor `scale` + `xwayland.force_zero_scaling` keeps XWayland apps crisp.
