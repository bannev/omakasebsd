-- The Try OmakaseBSD VM keeps its display's size when Hyprland's
-- configuration is loaded again.
--
-- follow-display gives each monitor the size of the app's window as a mode
-- of Hyprland's own, with hyprctl eval. A reload of the configuration
-- (Setup > Keyboard, a theme, hyprctl reload) applies the monitor rules of
-- the configuration files again, which ask for the preferred mode that
-- aquamarine read when the monitor appeared: the size at the start of the
-- session, not the window's. So for every monitor already there, this asks
-- for the size it has now. At the start of the session there are none yet,
-- and the configuration's rules apply.
--
-- try/setup.sh installs this in the user's
-- ~/.local/state/omarchy/toggles/hypr, whose files Omarchy's Hyprland
-- configuration loads after the user's own monitor rules, at every start
-- and reload.

for _, monitor in ipairs(hl.get_monitors()) do
  local width, height = tonumber(monitor.width), tonumber(monitor.height)
  if monitor.name and width and height and width > 0 and height > 0 then
    local rate = math.floor((tonumber(monitor.refresh_rate) or 60) + 0.5)
    hl.monitor({ output = monitor.name, mode = string.format("%dx%d@%d", width, height, rate) })
  end
end
