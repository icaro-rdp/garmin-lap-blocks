#!/usr/bin/env bash
set -euo pipefail

export PATH="/opt/homebrew/opt/openjdk@17/bin:/opt/homebrew/bin:$PATH"

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DEVICE="${1:-edge840}"
DEV_DIR="$HOME/Library/Application Support/Garmin/ConnectIQ/Devices"
KEY="$ROOT/connectiq/keys/developer_key.der"
OUT_DIR="$ROOT/connectiq/bin"
OUT="$OUT_DIR/LapBlocks-${DEVICE}.prg"

if ! command -v monkeyc >/dev/null 2>&1; then
  echo "Error: monkeyc not found. Install via: brew install --cask connectiq"
  exit 1
fi

if [[ ! -f "$KEY" ]]; then
  echo "Error: Developer key missing at $KEY"
  exit 1
fi

if [[ ! -d "$DEV_DIR/$DEVICE" ]]; then
  echo "Device profile '$DEVICE' not found in: $DEV_DIR"
  echo ""
  echo "One-time setup required (Garmin requires signing in inside SDK Manager):"
  echo "  1. Open /Applications/SdkManager.app"
  echo "  2. Sign in with your Garmin Developer account and go to the Devices tab"
  echo "  3. Download 'Edge 840' and 'Edge 540' (plus any other Edge models you want)"
  echo "  4. Re-run: ./scripts/build.sh $DEVICE"
  exit 2
fi

mkdir -p "$OUT_DIR"
echo "Building LapBlocks for $DEVICE..."
monkeyc -d "$DEVICE" -f "$ROOT/connectiq/monkey.jungle" -o "$OUT" -y "$KEY" -w
echo "Success: $OUT"
