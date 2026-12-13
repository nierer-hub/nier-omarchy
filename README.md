# NieR:Automata theme for Omarchy

A dark, inverted take on the game's menu look for Omarchy 4.6: beige lines and
text on brown-charcoal, one red-orange accent, square corners. Everything is
drawn in code, with one exception: the first background carries the YoRHa
logo, which is Square Enix's mark (`assets/yorha-logo-mask.png`, traced from a
fan wallpaper). It is here for personal use; leave that file out if you share
this folder, and the generator skips that background.

What it changes while the theme is current:

- **Colours** everywhere Omarchy themes reach (terminals, btop, Neovim, menus,
  notifications, lock screen, boot splash), from `theme/nier-automata/colors.toml`.
- **Windows** unfold from a horizontal line when they open and fold back when
  they close, workspaces slide sideways with a fade, borders are one beige
  pixel with a hard offset shadow (`hyprland.lua`). A short burst of
  interference (displaced bars, corner brackets, a scan line) plays over each
  window as it opens and closes.
- **Clicks**: a red ring spreads from the pointer on each left click, anywhere
  on the desktop; with the pod pointer it comes off the antenna. The click
  Super + N switches it off and on again. The click
  itself is passed on untouched (a non-consuming bind at the end of
  `hyprland.lua` announces it, `plugins/nier.core/Click.qml` draws it).
- **Bar**: `■ SYSTEM`, numbered workspaces with an inverted block that slides to
  the current one, your usual status icons, the clock, and CPU / MEM / GPU / VRAM
  readings, framed by two thin rules.
- **Menu**: clicking `■ SYSTEM` opens a full-screen MENU with OMARCHY, SYSTEM and
  POWER tabs. Its panel opens from a line with a glitch and dissolves when it
  closes. Keys: left and right arrows (or `Tab`, and `Q`/`E` outside OMARCHY)
  switch tabs, `1`-`3` jump, up and down select, `Enter` confirms, `Esc` goes
  back. OMARCHY is the Omarchy menu (Super + Space) in this style: the same
  rows, including those of `~/.config/omarchy/extensions/omarchy-menu.jsonc`,
  with the selected row's icon and details beside them. Type to search,
  `Enter` opens a submenu or runs a row, `Backspace` or `Esc` goes back up,
  `Alt` + `Enter` runs a row's alternative (Reboot to BIOS). It reads
  Omarchy's own `MenuModel.js`, so it follows the menu through updates.
  Right-clicking `■ SYSTEM` still opens the Omarchy menu itself; Super +
  Space changes the keyboard layout instead while this theme is current. Super + Return opens the MENU too
  while this theme is current (set at the end of `hyprland.lua`); for other
  bindings: `omarchy-shell nier.hub toggle` (also `omarchy`, `system`,
  `power`).
- **Launcher**: an APPLICATIONS panel in the same style: a search box and a
  numbered list on the left, the selected app's icon (toned into the palette)
  and details on the right. Type to filter, arrows or Tab to move, Enter to
  launch, Esc to clear and then close. Super + A opens it while this theme is
  current (set at the end of `hyprland.lua`); from elsewhere:
  `omarchy-shell nier.launcher toggle`.
  To have the Apps row of the Omarchy menu (Super + Space) open it as well,
  add this to `~/.config/omarchy/extensions/omarchy-menu.jsonc`; under other
  themes the row goes on opening Omarchy's own app grid:
  `"apps": {"icon":"󰀻","label":"Apps","aliases":["app","applications"],"provider":"apps","action":"omarchy-shell nier.launcher open 2>/dev/null || omarchy-shell omarchy.dock apps"},`
- **Omarchy menu** (optional): `tools/patch-menu.py` edits your own copy of
  the Omarchy menu (`omarchy plugin clone omarchy.menu`) so that it too opens
  from a line with a glitch and pixel-dissolves when dismissed, under this
  theme only. `tools/patch-menu.py --undo` puts the original back. Run it
  again after re-cloning the menu following an Omarchy update.
- **Background**: a dot-grid still, with thin lines drifting over it, a faint
  band sweeping down and small marks appearing on the grid.

- **Pod pointer** (optional): `install.sh` puts a cursor theme, `NieR-Pod`, in
  `~/.local/share/icons`: a pod with its arms hanging, the top of its cap being the point. The pod is
  the main pointer and stays over things that can be clicked and over text; the resize and move arrows, the busy spinner and the grab claw are drawn to
  match. The rest (forbidden, drag and drop) comes from Adwaita. Try it with `hyprctl setcursor NieR-Pod 24`, and keep it with

      gsettings set org.gnome.desktop.interface cursor-theme NieR-Pod

  plus `hl.env("XCURSOR_THEME", "NieR-Pod")` in `~/.config/hypr/looknfeel.lua`.
  It is not tied to the theme, so it stays when you switch to another.
  Redraw it from the drawings in `cursor/` with `tools/gen-cursor.py`.

- **Neovim** (optional, for a config of your own rather than Omarchy's):
  `extras/nvim/colors/nier.lua` is a colour scheme in the theme's palette.
  Copy it to `~/.config/nvim/colors/` and load it with `:colorscheme nier`.
  It also defines the `Alpha*` groups for an alpha-nvim start screen.

Switch to another theme and your own bar layout comes back; switch here again
and the NieR bar returns, including anything you rearranged in it.

## Install

    ./install.sh
    omarchy theme set nier-automata

`./uninstall.sh` removes it (switch to another theme first). Run `install.sh`
again after editing anything in this folder.

## Tuning

In `~/.config/omarchy/shell.toml` (your machine-wide overrides):

    [nier]
    background = "off"   # no moving lines and marks, just the still
    fps        = 15      # most updates a second; 1-240, default 60. Lower is choppier but lighter
    window-fx  = "off"   # no interference burst when windows open and close
    click-fx   = "off"   # no red ring on clicks
    menu       = "off"   # no full-screen MENU; SYSTEM then does nothing on left click
    launcher   = "off"   # no APPLICATIONS launcher
    menu-fx    = "off"   # no glitch on the Omarchy menu
    menu-look  = "off"   # the Omarchy menu keeps its own rows and lettering
    enabled    = "off"   # keep your own bar under this theme too

The moving background stands still under a fullscreen window and when
animations are off (`omarchy toggle animations`).

Window motion is in `theme/nier-automata/hyprland.lua`. If windows unfolding
from a line is too much, change `style = "gnomed"` to `style = "popin 94%"` on
the `windowsIn` and `windowsOut` lines.

The bar, the MENU and the launcher use IBM Plex Sans Condensed, with IBM Plex
Mono for readings, when they are installed (`sudo pacman -S ttf-ibm-plex`),
which is closer to the game's lettering. Without them the bar uses its own
font and the MENU Noto Sans. The MENU's sizes and letter spacing are named in
`plugins/nier.core/hub/Theme.qml`.

## Layout

    theme/nier-automata/   colors.toml, hyprland.lua, shell.toml, backgrounds/
    plugins/nier.core/     watches the theme; draws the moving background,
                           the window bursts and (in hub/) the MENU
    plugins/nier.*/        the bar widgets
    shared/NierLabel.qml   the label every text widget uses (copied in on install)
    bin/nier-sync          swaps the "bar" part of ~/.config/omarchy/shell.json
    hooks/20-nier-sync     runs it after every theme change
    layouts/               the NieR bar's starting layout
    tools/gen-background.sh  redraws the still

`shell.toml` is a filled-in copy of Omarchy's
`default/themed/shell.toml.tpl`; after an Omarchy update, compare the two for
new keys.

Backups of `shell.json` are kept in `~/.local/state/nier-omarchy/backups`
(`shell.json.pre-install` is the file as it was before the first install).
