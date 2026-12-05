#!/bin/sh
# Called by darkman at sunset/sunrise. Disabled when Settings > Automatic dark theme is off.
[ -f "$HOME/.local/state/materialos/auto-dark-off" ] && exit 0
exec materialos-theme "" light
