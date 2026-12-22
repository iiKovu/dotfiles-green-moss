# Green Moss Dotfiles

![Screenshot](assets/First.png)
![Screenshot](assets/Second.png)

## Palette

| Role       | Color |
| ---------- | ------ |
| Background | `#10120e` |
| Foreground | `#f3ece4` |
| Accent     | `#A3B18A` |
| Selection  | `#666b57` |


## Included

`common/` works in any session, `wayland/` is the Hyprland one.

- `common/`
  - `rofi` - Launcher and power menu (with a theme picker)
  - `kitty` - Terminal
  - `dunst` - Fallback notifications (the notch handles them)
  - `fish` - Shell, tide prompt and functions
  - `nvim` - Neovim (lazy.nvim, noirbuddy)
  - `yazi` - File manager
  - `themes/green_moss` - This preset's colors and wallpapers; `themes/current` points at it
  - `scripts` - `theme.sh` (switch presets), `build-gtk-theme.sh` (recolored Orchis GTK theme)
- `wayland/`
  - `hypr` - Hyprland (Lua config), keybindings, idle and lock
  - `quickshell` - The notch: clock, now playing, volume, notifications,
    Control Centre, calendar, system stats, workspace map and launcher actions
  - `scripts` - `wallpaper.sh`, `bar.sh` (starts the notch)

## Notch keys (Hyprland)

| Keys | Opens |
| ---- | ----- |
| `Super + D` | Control Centre |
| `Super + R` | Launcher actions (`>` actions, `@` windows, `#` clipboard, sums, timers) |
| `Super + Tab` | Workspace map |
| `Super + D` → Island | Notch / island |
| `Ctrl + J/K` | Move in the launcher |

## Installation

Clone the repository and copy/link the folders inside each group into
`~/.config/`, and each group's `scripts/` into `~/Documents/scripts/<group>/`.

```sh
git clone https://github.com/iiKovu/dotfiles-green-moss.git
cd dotfiles-green-moss
```

Wallpaper paths are set in `common/themes/green_moss/preset.sh`.
