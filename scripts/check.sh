#!/usr/bin/env bash
# Runs every check CI runs. Run it before each push (or install the hook:
# bash scripts/install-hooks.sh). Every thread/contributor uses this.
set -euo pipefail
cd "$(dirname "$0")/.."

step() { echo; echo "== $1"; }

step "Compliance"
bash scripts/compliance-check.sh

step "Format (stylua)"
stylua --check src

step "Lint (selene)"
selene src

step "Tests"
if command -v luau >/dev/null 2>&1; then
	for t in tests/*.spec.luau; do
		luau "$t"
	done
else
	echo "luau not installed; skipping (CI runs them)"
fi

step "Build (rojo)"
mkdir -p build Packages ServerPackages
rojo build default.project.json -o build/Game.rbxlx

echo
echo "All checks passed."
