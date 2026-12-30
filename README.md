# Omarchy Touchpad

Trackpad v2.1.0 adds an Omarchy bar widget for pointer speed, tap to click, natural scrolling, three- and four-finger gestures and a window overview. English and Spanish are included.

<img src="preview.png" alt="The Touchpad card: pointer speed, tap to click and natural scrolling on one tab, gestures on the other" width="810">

## Setup

Requires Omarchy Shell, Python 3 and Hyprland with Lua configuration. Review the gesture bindings in settings.py before enabling them. They override existing bindings. Check your touchpad name with `hyprctl devices`.

```sh
git clone https://github.com/jonaprieto/omarchy-touchpad ~/.config/omarchy/plugins/jonaprieto.trackpad
cd ~/.config/omarchy/plugins/jonaprieto.trackpad
python setup_device.py YOUR-TOUCHPAD-NAME
```

Add `require("hypr.trackpad")` once at the end of `~/.config/hypr/input.lua`. Then run

```sh
hyprctl reload
omarchy-shell shell reloadPlugins
omarchy plugin enable jonaprieto.trackpad --section right
```

The widget updates ~/.config/hypr/trackpad.lua and reloads Hyprland when you change a setting. It checks for manual edits before writing.

## Remove

Delete the `require("hypr.trackpad")` line from `~/.config/hypr/input.lua`, then run

```sh
omarchy plugin remove jonaprieto.trackpad
rm ~/.config/hypr/trackpad.lua
hyprctl reload
```

## License

[MIT](LICENSE), the same as Omarchy.
