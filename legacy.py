import json
from pathlib import Path
import subprocess
import sys

path = Path.home() / ".config/hypr/trackpad.lua"
defaults = [0, True, False, True, True, True, True, True, True]


def device_name():
    import re
    name = Path(__file__).with_name("device.txt").read_text().strip()
    if not re.fullmatch(r'[A-Za-z0-9_.:-]+', name):
        raise ValueError("Invalid device name")
    return name


def render(values):
    speed, tap, natural, spaces, console, menu, move, fullscreen, apps = values
    assert type(speed) is int and -10 <= speed <= 10
    assert all(type(v) is bool for v in values[1:])
    lines = ["-- " + json.dumps(values), "-- Managed by jonaprieto.trackpad",
             'hl.device({ name = "%s", sensitivity = %.1f })' % (device_name(), speed / 10),
             'hl.config({ input = { touchpad = { tap_to_click = %s, natural_scroll = %s } } })'
             % (json.dumps(tap), json.dumps(natural))]
    for active, fingers, directions in [
        (spaces, 3, ["left", "right"]), (console, 3, ["up"]), (menu, 3, ["down"]),
        (move, 4, ["left", "right"]), (fullscreen, 4, ["down"])
    ]:
        if not active:
            for direction in directions:
                lines.append('hl.gesture({ fingers = %d, direction = "%s", action = "unset" })' % (fingers, direction))
    if apps:
        lines.append('hl.gesture({ fingers = 4, direction = "up", action = function() hl.dispatch(hl.dsp.global("omarchy:menu.apps")) end })')
    return "\n".join(lines) + "\n"


