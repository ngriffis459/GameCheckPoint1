#!/usr/bin/env bash
# Installs a git pre-push hook that runs scripts/check.sh.
set -euo pipefail
cd "$(dirname "$0")/.."
hook=.git/hooks/pre-push
printf '#!/usr/bin/env bash\nexec bash scripts/check.sh\n' > "$hook"
chmod +x "$hook"
echo "Installed $hook"
