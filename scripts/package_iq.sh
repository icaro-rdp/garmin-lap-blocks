#!/usr/bin/env bash
set -euo pipefail

export PATH="/opt/homebrew/opt/openjdk@17/bin:/opt/homebrew/bin:$PATH"

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
DEV_DIR="$HOME/Library/Application Support/Garmin/ConnectIQ/Devices"
KEY="$ROOT/connectiq/keys/developer_key.der"
OUT_DIR="$ROOT/connectiq/bin"
OUT="$OUT_DIR/LapBlocks.iq"

if [[ ! -d "$DEV_DIR/edge840" || ! -d "$DEV_DIR/edge540" ]]; then
  echo "Warning: Connect IQ Store export (.iq) requires device profiles for every product listed in connectiq/manifest.xml."
  echo "Open /Applications/SdkManager.app -> Devices and download all Edge devices listed in connectiq/manifest.xml (or trim manifest.xml to the devices you downloaded)."
fi

mkdir -p "$OUT_DIR"
echo "Packaging release store bundle: $OUT"
monkeyc -e -r -f "$ROOT/connectiq/monkey.jungle" -o "$OUT" -y "$KEY" -w
echo "Success: $OUT"
