#!/usr/bin/env bash
# Change the screen brightness and show the new level as a notification
# with a progress bar. Usage: brightness.sh up|down

case "${1:-}" in
    up)   change=5%+; direction=1 ;;
    down) change=5%-; direction=-1 ;;
    *)    echo "usage: $0 up|down" >&2; exit 1 ;;
esac

if brightnessctl -q -c backlight -n1 set "$change" 2>/dev/null; then
    current=$(brightnessctl -c backlight get) || exit 1
    maximum=$(brightnessctl -c backlight max) || exit 1
else
    reading=$(ddcutil --terse getvcp 10) || exit 1
    if [[ ! $reading =~ ^VCP[[:blank:]]+10[[:blank:]]+C[[:blank:]]+([0-9]+)[[:blank:]]+([0-9]+)$ ]]; then
        printf 'Unexpected DDC brightness reading: %s\n' "$reading" >&2
        exit 1
    fi
    current=$((10#${BASH_REMATCH[1]}))
    maximum=$((10#${BASH_REMATCH[2]}))
    (( maximum > 0 )) || exit 1
    step=$(( (maximum * 5 + 50) / 100 ))
    (( step > 0 )) || step=1
    current=$(( current + direction * step ))
    (( current >= 1 )) || current=1
    (( current <= maximum )) || current=$maximum
    ddcutil setvcp 10 "$current" || exit 1
fi

(( maximum > 0 )) || exit 1
percent=$(( current * 100 / maximum ))

# The synchronous hint makes swaync replace the previous popup instead of stacking;
# the value hint renders as a progress bar
notify-send -a "Brightness" -i "display-brightness-symbolic" -t 1500 -u low \
    -h string:x-canonical-private-synchronous:brightness \
    -h int:value:"$percent" \
    "Brightness $percent%"
