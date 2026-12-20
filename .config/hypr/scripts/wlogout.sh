#!/usr/bin/env bash
# Toggle Quickshell power menu overlay.
set -euo pipefail

exec quickshell ipc call shell togglePowerMenu
