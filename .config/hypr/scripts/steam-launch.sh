#!/usr/bin/env bash
set -euo pipefail

export SDL_DBUS_SCREEN_SAVER_INHIBIT=0
export DBUS_FATAL_WARNINGS=0

# Bridge Steam Input X11 XTEST mouse/keyboard emulation to Wayland via uinput (extest)
if [[ -r /usr/lib32/libextest.so || -r /usr/lib/libextest.so ]]; then
    export LD_PRELOAD="libextest.so${LD_PRELOAD:+:$LD_PRELOAD}"
fi

exec /usr/bin/steam "$@"
