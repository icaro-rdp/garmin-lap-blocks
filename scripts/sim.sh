#!/usr/bin/env bash
set -euo pipefail

export PATH="/opt/homebrew/opt/openjdk@17/bin:/opt/homebrew/bin:$PATH"

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DEVICE="${1:-edge840}"
PRG="$ROOT/connectiq/bin/LapBlocks-${DEVICE}.prg"

"$ROOT/scripts/build.sh" "$DEVICE"

if ! pgrep -x "simulator" >/dev/null 2>&1; then
  echo "Starting Connect IQ Simulator..."
  open -a "/Applications/ConnectIQ.app"
  sleep 3
fi

echo "Launching $PRG on simulated $DEVICE..."
monkeydo "$PRG" "$DEVICE"
