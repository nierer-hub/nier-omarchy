#!/bin/bash
# Removes the NieR:Automata theme, its plugins, script and hook, and puts the
# bar layout back as it was. Backups of shell.json stay in
# ~/.local/state/nier-omarchy/backups.
set -euo pipefail

config_dir="${XDG_CONFIG_HOME:-$HOME/.config}/omarchy"
share_dir="${XDG_DATA_HOME:-$HOME/.local/share}/nier-omarchy"
state_dir="${XDG_STATE_HOME:-$HOME/.local/state}/nier-omarchy"

if [[ $(omarchy theme current 2>/dev/null) == "Nier Automata" ]]; then
  echo "uninstall: the NieR theme is the current one. Switch to another first, e.g.: omarchy theme set matte-black" >&2
  exit 1
fi

[[ -x $share_dir/bin/nier-sync ]] && "$share_dir/bin/nier-sync" --force-off
omarchy plugin disable nier.core >/dev/null 2>&1 || true

rm -f "$config_dir/hooks/theme-set.d/20-nier-sync"
for id in nier.core nier.frame nier.menu nier.workspaces nier.title nier.clock nier.sysstats; do
  rm -rf "${config_dir:?}/plugins/$id"
done
rm -rf "${config_dir:?}/themes/nier-automata" "${share_dir:?}"
rm -rf "${XDG_DATA_HOME:-$HOME/.local/share}/icons/NieR-Pod"
rm -f "$state_dir/mode" "$state_dir/lock" "$state_dir/bar.nier.json" "$state_dir/bar.user.json"
omarchy-shell -q shell rescanPlugins >/dev/null 2>&1 || true

echo "Removed. Backups of shell.json are kept in $state_dir/backups"
