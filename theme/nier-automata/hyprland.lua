-- NieR:Automata-inspired look. A hand-made theme file: it replaces the one
-- generated from default/themed/hyprland.lua.tpl, so it sets the border
-- colours itself.
local active_border_color = "rgb(dad4bb)"
local inactive_border_color = "rgba(4e4b42ff)"

hl.config({
  general = {
    gaps_in = 4,
    gaps_out = 8,
    border_size = 1,
    col = {
      active_border = active_border_color,
      inactive_border = inactive_border_color,
    },
  },

  group = {
    col = {
      border_active = active_border_color,
      border_inactive = inactive_border_color,
    },
  },

  decoration = {
    rounding = 0,
    -- A hard, unblurred offset shadow, as under the game's menu panels.
    shadow = {
      enabled = true,
      sharp = true,
      range = 4,
      offset = "4 4",
      color = "rgba(0f0e0c99)",
      color_inactive = "rgba(0f0e0c4d)",
    },
    blur = { enabled = false },
  },
})

-- Crisp and flat: a fast start that settles with no overshoot.
hl.curve("nierOut", { type = "bezier", points = { { 0.16, 1 }, { 0.3, 1 } } })
hl.curve("nierExit", { type = "bezier", points = { { 0.4, 0 }, { 1, 1 } } })

-- Speed is in tenths of a second.
hl.animation({ leaf = "global", enabled = true, speed = 6, bezier = "nierOut" })
hl.animation({ leaf = "windows", enabled = true, speed = 2.4, bezier = "nierOut" })
-- A window unfolds from a horizontal line and folds back into it.
hl.animation({ leaf = "windowsIn", enabled = true, speed = 2.2, bezier = "nierOut", style = "gnomed" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 1.4, bezier = "nierExit", style = "gnomed" })
hl.animation({ leaf = "windowsMove", enabled = true, speed = 2.4, bezier = "nierOut" })
hl.animation({ leaf = "fadeIn", enabled = true, speed = 1.4, bezier = "linear" })
hl.animation({ leaf = "fadeOut", enabled = true, speed = 1.2, bezier = "linear" })
hl.animation({ leaf = "fade", enabled = true, speed = 2.0, bezier = "nierOut" })
hl.animation({ leaf = "fadeSwitch", enabled = false })
hl.animation({ leaf = "fadeShadow", enabled = true, speed = 1.5, bezier = "linear" })
hl.animation({ leaf = "border", enabled = true, speed = 1.6, bezier = "linear" })
hl.animation({ leaf = "borderangle", enabled = false })
hl.animation({ leaf = "layers", enabled = true, speed = 2.2, bezier = "nierOut" })
hl.animation({ leaf = "layersIn", enabled = true, speed = 2.2, bezier = "nierOut", style = "fade" })
hl.animation({ leaf = "layersOut", enabled = true, speed = 1.2, bezier = "linear", style = "fade" })
hl.animation({ leaf = "fadeLayersIn", enabled = true, speed = 1.4, bezier = "linear" })
hl.animation({ leaf = "fadeLayersOut", enabled = true, speed = 1.1, bezier = "linear" })
-- A short sideways travel with a fade, like changing tabs in the game's menu.
hl.animation({ leaf = "workspaces", enabled = true, speed = 2.6, bezier = "nierOut", style = "slidefade 12%" })
-- specialWorkspaceIn/Out stay as the Quake console sets them (default/hypr/qconsole.lua).

-- The theme's own shell layers move themselves.
hl.layer_rule({ match = { namespace = "^nier-(background|fx|click|hub|launcher)$" }, no_anim = true, animation = "none" })

-- Super + Return opens the NieR MENU (the bar's SYSTEM label) while this theme
-- is current. It opens a terminal in other themes; Super + Q still does here.
o.rebind("SUPER + RETURN", "NieR menu", "omarchy-shell -q nier.hub toggle")

-- The Omarchy menu is the MENU's first tab under this theme, so Super + Space
-- is free for changing the keyboard layout (the next of those in kb_layout).
-- Right-clicking the bar's SYSTEM label still opens the Omarchy menu.
o.rebind("SUPER + SPACE", "Next keyboard layout", "hyprctl switchxkblayout all next")

-- Super + A opens the APPLICATIONS launcher while this theme is current. It is
-- "select all" in other themes, which Ctrl + A does everywhere anyway.
o.rebind("SUPER + A", "NieR launcher", "omarchy-shell -q nier.launcher toggle")

-- Every left click is announced as a "nierclick x y" event, for the red ring
-- that the shell draws at the pointer (plugins/nier.core/Click.qml; [nier]
-- click-fx in shell.toml). The click still goes to whatever is under it.
hl.bind("mouse:272", function()
  local pos = hl.get_cursor_pos()
  if pos then
    hl.dispatch(hl.dsp.event("nierclick " .. math.floor(pos.x) .. " " .. math.floor(pos.y)))
  end
end, { non_consuming = true })

-- Super + N switches that ring off and on again.
o.bind("SUPER + N", "Toggle click effect", "omarchy-shell -q nier.click toggle")
