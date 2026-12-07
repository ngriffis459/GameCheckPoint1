#!/usr/bin/env bash
# Builds build/Game.rbxlx from source. Open that file in Roblox Studio.
set -euo pipefail
cd "$(dirname "$0")/.."

bash scripts/compliance-check.sh

# Fetch packages only when wally.toml lists any.
if grep -qE '^[A-Za-z]+[[:space:]]*=[[:space:]]*"[^"]+/[^"]+@' wally.toml; then
	wally install
fi

# wally removes Packages/ when there are no shared deps; Rojo needs it to exist.
mkdir -p build Packages ServerPackages
rojo build default.project.json -o build/Game.rbxlx
echo "Built build/Game.rbxlx"
