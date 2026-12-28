import json
from pathlib import Path
import subprocess
import sys
import time

path = Path.home() / ".config/hypr/trackpad.lua"
navigation = ["prevWindow", "nextWindow", "nextTab", "prevTab",
              "prevSpace", "nextSpace", "overview", "desktop", "apps", "desktop"]
directions = [(n, d) for n in (3, 4) for d in ("left", "right", "up", "down")]
directions += [(4, "pinchin"), (4, "pinchout")]
actions = {
    "prevTab": 'tab("CTRL SHIFT")', "nextTab": 'tab("CTRL")',
    "nextWindow": "cycle(1)",
    "prevWindow": "cycle(-1)",
    "prevSpace": 'hl.dsp.focus({ workspace = "r-1" })',
    "nextSpace": 'hl.dsp.focus({ workspace = "r+1" })',
    "moveLeft": 'hl.dsp.window.move({ workspace = "r-1" })',
    "moveRight": 'hl.dsp.window.move({ workspace = "r+1" })',
    "overview": 'hl.dsp.global("trackpad:overview")',
    "apps": 'hl.dsp.global("omarchy:menu.apps")',
    "menu": 'hl.dsp.global("omarchy:menu.root")',
    "desktop": "desktop",
    "console": '"special", workspace_name = "qconsole"',
    "full": '"fullscreen"', "off": None,
}

helpers = """
local function tab(mods)
  return function()
    hl.dispatch(hl.dsp.send_key_state({ mods = mods, key = "Tab", state = "down" }))
    hl.timer(function()
      hl.dispatch(hl.dsp.send_key_state({ mods = mods, key = "Tab", state = "up" }))
    end, { timeout = 50, type = "oneshot" })
  end
end

-- Keep the traversal order independent of focus history and stacking order.
local function cycle(step)
  return function()
    local list = {}
    for _, w in ipairs(hl.get_windows()) do
      local ws = w.workspace
      if ws and not ws.special and w.mapped and not w.hidden and w.accepts_input then
        table.insert(list, { id = ws.id, addr = w.address })
      end
    end
    if #list == 0 then return end
    table.sort(list, function(a, b)
      if a.id ~= b.id then return a.id < b.id end
      return a.addr < b.addr
    end)
    local current = hl.get_active_window()
    local index = step > 0 and 0 or 1
    for i, item in ipairs(list) do
      if current and current.address == item.addr then index = i break end
    end
    local target = "address:" .. list[(index - 1 + step) % #list + 1].addr
    hl.dispatch(hl.dsp.focus({ window = target }))
    local w = hl.get_window(target)
    if w and w.floating then
      hl.dispatch(hl.dsp.window.alter_zorder({ mode = "top", window = w }))
    end
  end
end

local function desktop()
  local ws = hl.get_active_workspace()
  local target = ws and ws.is_empty and "previous_per_monitor" or "empty"
  hl.dispatch(hl.dsp.focus({ workspace = target }))
end
"""


def device_name():
    import re
    name = Path(__file__).with_name("device.txt").read_text().strip()
    if not re.fullmatch(r'[A-Za-z0-9_.:-]+', name):
        raise ValueError("Invalid device name")
    return name


def render(values):
    speed, tap, natural, *choices = values
    if (type(speed) is not int or not -10 <= speed <= 10 or
            type(tap) is not bool or type(natural) is not bool or
            len(choices) != len(directions)):
        raise ValueError("Invalid trackpad settings")
    lines = ["-- " + json.dumps(values), "-- Managed by jonaprieto.trackpad",
             'hl.device({ name = "%s", sensitivity = %.1f })' % (device_name(), speed / 10),
             'hl.config({ input = { touchpad = { tap_to_click = %s, natural_scroll = %s } } })'
             % (json.dumps(tap), json.dumps(natural)), helpers]
    for (n, direction), choice in zip(directions, choices):
        prefix = 'hl.gesture({ fingers = %d, direction = "%s", action = ' % (n, direction)
        if n == 3 or direction in ("left", "right", "down"):
            lines.append(prefix + '"unset" })')
        action = actions[choice]
        if action:
            if action.startswith("hl.dsp."):
                action = "function() hl.dispatch(" + action + ") end"
            lines.append(prefix + action + " })")
    return "\n".join(lines) + "\n"


def write(data):
    temp = path.with_suffix(".lua.tmp")
    temp.write_text(data)
    temp.replace(path)


def reload():
    subprocess.run(["hyprctl", "reload"], check=True, stdout=subprocess.DEVNULL)
    time.sleep(0.15)
    if subprocess.check_output(["hyprctl", "configerrors"]).strip():
        raise RuntimeError("Hyprland configuration error")


if __name__ == "__main__":
    old = path.read_text()
    values = json.loads(old.splitlines()[0][3:])
    migrate = sys.argv[1:] == ["migrate"] and len(values) == 13
    if migrate:
        import runpy
        # Verify the previous settings before replacing generated bindings.
        if old != runpy.run_path(str(Path(__file__).with_name("previous.py")))["render"](values):
            raise ValueError("Unexpected manual edits")
    elif old != render(values):
        raise ValueError("Unexpected manual edits")
    if len(sys.argv) == 2:
        if migrate:
            if values[3:7] == ["prevTab", "nextTab", "nextWindow", "prevWindow"]:
                values[3:7] = navigation[:4]
        else:
            values = json.loads(sys.argv[1])
        write(render(values))
        try:
            reload()
        except Exception:
            write(old)
            reload()
            raise
    print(json.dumps(values))
