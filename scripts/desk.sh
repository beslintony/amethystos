#!/usr/bin/env bash
# Launch AmethystOS Wired USB-C Desk Mode on a host computer via scrcpy.
#
# Because the Redmi Note 14 Pro+ 5G lacks USB-C DisplayPort Alt Mode, this
# script creates a native Android virtual desktop display over USB-C with
# 60 fps video, audio forwarding, and UHID mouse/keyboard input.
#
# Environment:
#   DESK_RES   virtual display resolution/dpi (default: 1920x1080/240)
#   DESK_FPS   max framerate (default: 60)
#   DESK_BITRATE video bitrate (default: 12M)
set -euo pipefail

DESK_RES="${DESK_RES:-1920x1080/240}"
DESK_FPS="${DESK_FPS:-60}"
DESK_BITRATE="${DESK_BITRATE:-12M}"

if ! command -v scrcpy >/dev/null 2>&1; then
    echo "scrcpy is required (v3.0+ for --new-display)." >&2
    echo "Install from https://github.com/Genymobile/scrcpy" >&2
    exit 1
fi

echo "Starting AmethystOS Desk ($DESK_RES @ ${DESK_FPS}fps, $DESK_BITRATE)..."
exec scrcpy \
    --new-display="$DESK_RES" \
    --max-fps="$DESK_FPS" \
    --video-bit-rate="$DESK_BITRATE" \
    --keyboard=uhid \
    --mouse=uhid \
    --stay-awake \
    --window-title="AmethystOS Desk" \
    "$@"
