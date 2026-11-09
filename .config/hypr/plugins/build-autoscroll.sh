#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC_DIR="$SCRIPT_DIR/src/hypr-autoscroll"
OUT_SO="$SCRIPT_DIR/hypr-autoscroll.so"

echo "Building hypr-autoscroll plugin..."
make -C "$SRC_DIR" clean all PKG_CONFIG_PATH="/var/cache/hyprpm/pda/headersRoot/share/pkgconfig:/var/cache/hyprpm/pda/headersRoot/lib/pkgconfig:${PKG_CONFIG_PATH:-}"

cp -f "$SRC_DIR/build/hypr-autoscroll.so" "$OUT_SO"
chmod +x "$OUT_SO"
echo "Successfully built and copied to $OUT_SO"
