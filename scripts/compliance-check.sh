#!/usr/bin/env bash
# Fails if the source contains patterns that can get a Roblox account or
# experience moderated. See docs/COMPLIANCE.md for the reasons behind each.
# Run locally with: bash scripts/compliance-check.sh
set -uo pipefail
cd "$(dirname "$0")/.."

fail=0
check() {
	local label="$1" pattern="$2"
	local hits
	hits=$(grep -rniE --include='*.luau' --include='*.lua' --include='*.json' "$pattern" src default.project.json 2>/dev/null)
	if [ -n "$hits" ]; then
		echo "FAIL: $label"
		echo "$hits" | sed 's/^/    /'
		fail=1
	fi
}

# Remote code: the classic free-model backdoor patterns.
check "loadstring (runs arbitrary code)" 'loadstring'
check "getfenv/setfenv (used to hide code)" '\b(get|set)fenv\b'
check "require() of an asset id (loads unknown remote code)" 'require[[:space:]]*\(?[[:space:]]*[0-9]{4,}'
check "string.char/byte obfuscation" 'string\.(char|reverse)\([[:space:]]*[0-9]+[[:space:]]*,[[:space:]]*[0-9]+[[:space:]]*,'

# Off-platform traffic and payments.
check "HttpService (no off-platform calls or data collection)" 'HttpService'
check "off-platform payment or social links" '(paypal|cash\.?app|venmo|patreon|ko-fi|discord\.(gg|com/invite)|bit\.ly|tinyurl)'

# Deceptive text.
check "free Robux / Robux generator text" '(free[[:space:]]*robux|robux[[:space:]]*generator|get[[:space:]]*robux)'

# Assets: every rbxassetid must be one we uploaded and listed.
allow="scripts/asset-allowlist.txt"
while IFS= read -r id; do
	if ! grep -qx "$id" "$allow" 2>/dev/null; then
		echo "FAIL: asset id $id is not in $allow (only list assets you uploaded yourself)"
		fail=1
	fi
done < <(grep -rhoE '(rbxassetid://|roblox\.com/asset/\?id=)[0-9]+' src default.project.json 2>/dev/null | grep -oE '[0-9]+$' | sort -u)

# Binary/XML model files can hide scripts; the repo should only hold source.
models=$(git ls-files '*.rbxm' '*.rbxmx' '*.rbxl' '*.rbxlx' 2>/dev/null)
if [ -n "$models" ]; then
	echo "FAIL: model/place files are committed (review them for hidden scripts, then build from source instead):"
	echo "$models" | sed 's/^/    /'
	fail=1
fi

if [ "$fail" -eq 0 ]; then
	echo "Compliance check passed."
fi
exit "$fail"
