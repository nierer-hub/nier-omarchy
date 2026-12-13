#!/bin/bash
# Installs the NieR:Automata theme for Omarchy: the theme itself, the nier.*
# shell plugins, and the script and hook that swap the bar layout with the
# theme. Copies files; nothing existing is removed, and shell.json is backed up
# first. Run it again after editing anything here to update the installed copy.
set -euo pipefail

src="$(dirname "$(readlink -f "$0")")"
config_dir="${XDG_CONFIG_HOME:-$HOME/.config}/omarchy"
share_dir="${XDG_DATA_HOME:-$HOME/.local/share}/nier-omarchy"
state_dir="${XDG_STATE_HOME:-$HOME/.local/state}/nier-omarchy"
theme_dir="$config_dir/themes/nier-automata"
label_users=(nier.menu nier.title nier.clock nier.sysstats)

for tool in omarchy omarchy-shell jq rsync flock; do
  command -v "$tool" >/dev/null || { echo "install: $tool is needed and was not found" >&2; exit 1; }
done
[[ -d $config_dir ]] || { echo "install: $config_dir does not exist; is this an Omarchy machine?" >&2; exit 1; }

mkdir -p "$state_dir/backups"
if [[ -f $config_dir/shell.json && ! -f $state_dir/backups/shell.json.pre-install ]]; then
  cp -p "$config_dir/shell.json" "$state_dir/backups/shell.json.pre-install"
fi

echo "Theme -> $theme_dir"
mkdir -p "$theme_dir"
rsync -a --delete "$src/theme/nier-automata/" "$theme_dir/"

updating=false
[[ -d $config_dir/plugins/nier.core ]] && updating=true

echo "Plugins -> $config_dir/plugins"
mkdir -p "$config_dir/plugins"
for plugin in "$src"/plugins/nier.*/; do
  id=$(basename "$plugin")
  rsync -a --delete --exclude NierLabel.qml "$plugin" "$config_dir/plugins/$id/"
done
# A plugin can only load QML from its own folder, so each widget that uses the
# shared label gets a copy of it.
for id in "${label_users[@]}"; do
  cp "$src/shared/NierLabel.qml" "$config_dir/plugins/$id/NierLabel.qml"
done
for plugin in "$config_dir"/plugins/nier.*/; do
  omarchy plugin validate "$plugin" >/dev/null || { echo "install: $(basename "$plugin") did not validate" >&2; exit 1; }
done

echo "Bar switching -> $share_dir"
mkdir -p "$share_dir/bin" "$share_dir/layouts" "$config_dir/hooks/theme-set.d"
install -m 755 "$src/bin/nier-sync" "$share_dir/bin/nier-sync"
install -m 644 "$src/layouts/bar.nier.default.json" "$share_dir/layouts/bar.nier.default.json"
install -m 755 "$src/hooks/20-nier-sync" "$config_dir/hooks/theme-set.d/20-nier-sync"

# The pod pointer is only put in place; README.md says how to switch to it.
icons_dir="${XDG_DATA_HOME:-$HOME/.local/share}/icons"
echo "Cursor -> $icons_dir/NieR-Pod"
mkdir -p "$icons_dir"
rsync -a --delete "$src/cursor/NieR-Pod/" "$icons_dir/NieR-Pod/"
# Hyprland keeps the shapes it has loaded and ignores a request for the theme
# it already has, so when the pod is the pointer in use it is switched away
# and back to pick up redrawn shapes.
if [[ ${XCURSOR_THEME:-} == NieR-Pod ]] && command -v hyprctl >/dev/null; then
  hyprctl setcursor Adwaita "${XCURSOR_SIZE:-24}" >/dev/null 2>&1 || true
  hyprctl setcursor NieR-Pod "${XCURSOR_SIZE:-24}" >/dev/null 2>&1 || true
fi

omarchy-shell -q shell rescanPlugins >/dev/null 2>&1 || true
omarchy plugin enable nier.core >/dev/null
# The running shell can keep a widget's old code after its files change, so a
# reinstall restarts it to be sure the new code is the one loaded.
if [[ ${updating:-false} == true ]] && command -v omarchy-restart-shell >/dev/null; then
  omarchy-restart-shell >/dev/null 2>&1 || true
  sleep 2
fi

# The bar, the MENU and the launcher are set in IBM Plex; without it they fall
# back to the bar's own font and Noto Sans.
if command -v fc-list >/dev/null && [[ -z $(fc-list "IBM Plex Sans Condensed" family) ]]; then
  echo "Note: IBM Plex is not installed; for the intended lettering: sudo pacman -S ttf-ibm-plex"
fi

if [[ $(omarchy theme current 2>/dev/null) == "Nier Automata" ]]; then
  # Already on the theme: pick up the new files now.
  # Setting the theme again picks its own background, so the one in use is put back.
  background=$(basename "$(readlink "${XDG_STATE_HOME:-$HOME/.local/state}/omarchy/current/background" 2>/dev/null)" 2>/dev/null || true)
  omarchy theme set nier-automata >/dev/null 2>&1 || true
  current="${XDG_STATE_HOME:-$HOME/.local/state}/omarchy/current/theme/backgrounds/$background"
  [[ -n $background && -f $current ]] && omarchy theme bg set "$current" >/dev/null 2>&1 || true
  echo "Installed and refreshed."
else
  echo "Installed. Switch to it with: omarchy theme set nier-automata"
fi
