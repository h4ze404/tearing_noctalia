--!nonstrict
-- Gamemode: enable tearing for fullscreen apps.
--
-- Supports:
--   - Hyprland (Lua config): toggles general.allow_tearing + an "immediate" fullscreen window rule via `hyprctl eval`.
--   - Umbriel: toggles `output.<name>.tearing` for all outputs via `umbriel config set` (runtime override).
--
-- This plugin does NOT touch animations, shadows, blur or other compositor effects.

local ruleExpr = table.concat({
  "NOCTALIA_GAMEMODE_RULE = NOCTALIA_GAMEMODE_RULE or hl.window_rule({",
  'name = "noctalia gamemode tearing",',
  'match = { class = ".*", fullscreen = true },',
  "immediate = true,",
  "});",
}, " ")

local backend = nil -- "hyprland" | "umbriel" | "unknown"
local on = false
local busy = true

local function render()
  if backend == "unknown" then
    shortcut.setLabel("Gamemode N/A")
    shortcut.setIcon("device-gamepad-2", "device-gamepad")
    shortcut.setActive(false)
    shortcut.setEnabled(false)
    return
  end
  shortcut.setLabel(if on then "Gamemode On" else "Gamemode Off")
  shortcut.setIcon("device-gamepad-2", "device-gamepad")
  shortcut.setActive(on)
  shortcut.setEnabled(not busy)
end

local function notifyUnsupported()
  noctalia.notifyError("Gamemode", "No supported compositor detected (need Hyprland or Umbriel).")
end

-- Umbriel helpers (shell does JSON/text parsing so luau stays simple).
local umbrielSetExpr = [[python3 -c '
import json, subprocess, sys, re
val = sys.argv[1].lower() == "true"
r = subprocess.run(["umbriel", "outputs", "--json"], capture_output=True, text=True)
names = []
if r.returncode == 0 and r.stdout.strip():
    try:
        d = json.loads(r.stdout)
        if isinstance(d, dict):
            for k in ("outputs", "items", "data"):
                if isinstance(d.get(k), list):
                    d = d[k]
                    break
        if isinstance(d, list):
            for o in d:
                if isinstance(o, dict):
                    n = o.get("name") or o.get("connector") or o.get("output")
                    if n: names.append(str(n))
                elif isinstance(o, str):
                    names.append(o)
    except Exception:
        pass
if not names:
    r2 = subprocess.run(["umbriel", "outputs"], capture_output=True, text=True)
    for line in (r2.stdout or "").splitlines():
        if not line or line[:1].isspace():
            continue
        line = line.strip()
        if not line or line.lower().startswith(("output", "name", "---", "===", "config", "no ", "modes")):
            continue
        parts = line.split()
        if not parts:
            continue
        if parts[0].lower() == "output" and len(parts) > 1:
            tok = parts[1].strip(":")
        else:
            tok = parts[0].strip(":")
        # connector names look like HDMI-A-1 / DP-1 / eDP-1
        if re.match(r"^[A-Za-z][A-Za-z0-9-]*-\d+", tok):
            names.append(tok)
seen = set()
out = []
for n in names:
    if n not in seen:
        seen.add(n)
        out.append(n)
if not out:
    print("no outputs")
    sys.exit(2)
bad = 0
for n in out:
    rr = subprocess.run(["umbriel", "config", "set", f"output.{n}.tearing", "true" if val else "false"], capture_output=True, text=True)
    if rr.returncode != 0:
        bad += 1
        sys.stderr.write((rr.stderr or rr.stdout or "").strip() + "\n")
sys.exit(1 if bad else 0)
' ]]

local umbrielGetExpr = [[python3 -c '
import json, subprocess, sys, re
r = subprocess.run(["umbriel", "outputs", "--json"], capture_output=True, text=True)
names = []
if r.returncode == 0 and r.stdout.strip():
    try:
        d = json.loads(r.stdout)
        if isinstance(d, dict):
            for k in ("outputs", "items", "data"):
                if isinstance(d.get(k), list):
                    d = d[k]
                    break
        if isinstance(d, list):
            for o in d:
                if isinstance(o, dict):
                    n = o.get("name") or o.get("connector") or o.get("output")
                    if n: names.append(str(n))
                elif isinstance(o, str):
                    names.append(o)
    except Exception:
        pass
if not names:
    r2 = subprocess.run(["umbriel", "outputs"], capture_output=True, text=True)
    for line in (r2.stdout or "").splitlines():
        if not line or line[:1].isspace():
            continue
        line = line.strip()
        if not line or line.lower().startswith(("output", "name", "---", "===", "config", "no ", "modes")):
            continue
        parts = line.split()
        if not parts:
            continue
        if parts[0].lower() == "output" and len(parts) > 1:
            tok = parts[1].strip(":")
        else:
            tok = parts[0].strip(":")
        # connector names look like HDMI-A-1 / DP-1 / eDP-1
        if re.match(r"^[A-Za-z][A-Za-z0-9-]*-\d+", tok):
            names.append(tok)
seen = set()
out = []
for n in names:
    if n not in seen:
        seen.add(n)
        out.append(n)
if not out:
    print("unknown")
    sys.exit(0)
# on when any output has tearing enabled
for n in out:
    rr = subprocess.run(["umbriel", "config", "get", f"output.{n}.tearing"], capture_output=True, text=True)
    v = (rr.stdout or "").strip().lower()
    if v == "true":
        print("true")
        sys.exit(0)
print("false")
' ]]

local function refreshUmbriel()
  noctalia.runAsync({ "sh", "-c", umbrielGetExpr }, function(result)
    if result.exitCode == 0 then
      local v = tostring(result.stdout or ""):gsub("%s+$", "")
      on = (v == "true")
    end
    busy = false
    render()
  end)
end

local function applyUmbriel(next)
  local cmd = umbrielSetExpr .. " " .. (if next then "true" else "false")
  noctalia.runAsync({ "sh", "-c", cmd }, function(result)
    if result.exitCode ~= 0 then
      local err = tostring(result.stderr or result.stdout or "unknown error")
      noctalia.notifyError("Gamemode", "Umbriel rejected the toggle: " .. err)
      refreshUmbriel()
      return
    end
    on = next
    busy = false
    render()
  end)
end

-- Hyprland backend
local function refreshHyprland(syncRule)
  noctalia.runAsync({ "hyprctl", "getoption", "general:allow_tearing" }, function(result)
    on = result.exitCode == 0 and result.stdout:find("bool:%s*true") ~= nil
    if syncRule and on then
      -- make sure the immediate rule matches the enabled master switch
      local expr = ruleExpr .. string.format(
        "NOCTALIA_GAMEMODE_RULE:set_enabled(%s); hl.config({ general = { allow_tearing = %s } })",
        tostring(true),
        tostring(true)
      )
      noctalia.runAsync({ "hyprctl", "eval", expr }, function(_)
        busy = false
        render()
      end)
    else
      busy = false
      render()
    end
  end)
end

local function applyHyprland(next)
  local expr = ruleExpr .. string.format(
    "NOCTALIA_GAMEMODE_RULE:set_enabled(%s); hl.config({ general = { allow_tearing = %s } })",
    tostring(next),
    tostring(next)
  )
  noctalia.runAsync({ "hyprctl", "eval", expr }, function(result)
    if result.exitCode ~= 0 then
      noctalia.notifyError("Gamemode", "Hyprland rejected the toggle: " .. tostring(result.stderr))
      refreshHyprland(false)
      return
    end
    on = next
    busy = false
    render()
  end)
end

local function initForBackend(name)
  backend = name
  if backend == "hyprland" then
    -- Create the named rule once, disabled by default, then mirror current state.
    noctalia.runAsync({ "hyprctl", "eval", ruleExpr .. "NOCTALIA_GAMEMODE_RULE:set_enabled(false)" }, function()
      refreshHyprland(true)
    end)
  elseif backend == "umbriel" then
    refreshUmbriel()
  else
    busy = false
    notifyUnsupported()
    render()
  end
end

local function detect()
  busy = true
  render()
  -- Prefer the actually running compositor.
  noctalia.runAsync({
    "sh", "-c",
    "if [ -n \"$HYPRLAND_INSTANCE_SIGNATURE\" ]; then echo hyprland; " ..
    "elif [ -n \"$UMBRIEL_SOCKET\" ]; then echo umbriel; " ..
    "elif command -v hyprctl >/dev/null 2>&1 && hyprctl version >/dev/null 2>&1; then echo hyprland; " ..
    "elif command -v umbriel >/dev/null 2>&1; then echo umbriel; " ..
    "else echo unknown; fi"
  }, function(result)
    local name = tostring(result.stdout or ""):gsub("%s+$", "")
    if name ~= "hyprland" and name ~= "umbriel" then
      name = "unknown"
    end
    initForBackend(name)
  end)
end

render()
detect()

function onClick()
  if busy or backend == nil or backend == "unknown" then
    return
  end
  busy = true
  render()
  if backend == "hyprland" then
    applyHyprland(not on)
  elseif backend == "umbriel" then
    applyUmbriel(not on)
  end
end

function onRightClick()
  if busy then
    return
  end
  busy = true
  render()
  if backend == "hyprland" then
    refreshHyprland(false)
  elseif backend == "umbriel" then
    refreshUmbriel()
  else
    busy = false
    detect()
  end
end

-- Allows testing/automation: noctalia msg plugin h4ze404/gamemode:toggle all toggle
function onIpc(event)
  if event == "toggle" then
    onClick()
  elseif event == "status" then
    onRightClick()
  end
end
