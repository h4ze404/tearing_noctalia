--!nonstrict
-- Gamemode: enable Hyprland tearing for fullscreen apps.
--
-- Hyprland needs two things for tearing:
--   1. general.allow_tearing = true   (master switch)
--   2. an "immediate" window rule for the window (we use fullscreen = true)
--
-- This plugin does NOT touch animations, shadows, blur or other Hyprland effects.

local ruleExpr = table.concat({
  "NOCTALIA_GAMEMODE_RULE = NOCTALIA_GAMEMODE_RULE or hl.window_rule({",
  'name = "noctalia gamemode tearing",',
  'match = { class = ".*", fullscreen = true },',
  "immediate = true,",
  "});",
}, " ")

local on = false
local busy = false
local apply

local function render()
  shortcut.setLabel(if on then "Gamemode On" else "Gamemode Off")
  shortcut.setIcon("device-gamepad-2", "device-gamepad")
  shortcut.setActive(on)
  shortcut.setEnabled(not busy)
end

-- Read the real Hyprland value so the tile survives a compositor restart.
local function refresh(syncRule)
  noctalia.runAsync({ "hyprctl", "getoption", "general:allow_tearing" }, function(result)
    on = result.exitCode == 0 and result.stdout:find("bool:%s*true") ~= nil
    if syncRule and on then
      apply(true) -- make sure the immediate rule matches the enabled master switch
    else
      render()
    end
  end)
end

local function apply(next)
  local expr = ruleExpr .. string.format(
    "NOCTALIA_GAMEMODE_RULE:set_enabled(%s); hl.config({ general = { allow_tearing = %s } })",
    tostring(next),
    tostring(next)
  )
  noctalia.runAsync({ "hyprctl", "eval", expr }, function(result)
    if result.exitCode ~= 0 then
      noctalia.notifyError("Gamemode", "Hyprland rejected the toggle: " .. tostring(result.stderr))
      refresh(false)
    else
      on = next
    end
    busy = false
    render()
  end)
end

-- Create the named rule once, disabled by default, then mirror current state.
noctalia.runAsync({ "hyprctl", "eval", ruleExpr .. "NOCTALIA_GAMEMODE_RULE:set_enabled(false)" }, function()
  refresh(true)
end)

render()

function onClick()
  if busy then
    return
  end
  busy = true
  render()
  apply(not on)
end

function onRightClick()
  refresh(false)
end

-- Allows testing/automation: noctalia msg plugin h4ze404/gamemode:toggle all toggle
function onIpc(event)
  if event == "toggle" then
    onClick()
  elseif event == "status" then
    refresh(false)
  end
end
