"""Initialize a fresh installation without overwriting existing settings."""
from pathlib import Path
import re
import sys

if __name__ == "__main__":
    if len(sys.argv) != 2 or not re.fullmatch(r'[A-Za-z0-9_.:-]+', sys.argv[1]):
        sys.exit("Pass the touchpad name from hyprctl devices")
    from settings import path, render, navigation
    device = Path(__file__).with_name("device.txt")
    if path.exists():
        sys.exit(f"Already configured: {path}")
    device.write_text(sys.argv[1])
    with path.open("x") as out:
        out.write(render([0, True, False, *navigation]))
