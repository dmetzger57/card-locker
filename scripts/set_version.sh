#!/bin/bash
# Sets the app version and bumps the build number: scripts/set_version.sh 0.2   (or make version V=0.2)
set -euo pipefail
cd "$(dirname "$0")/.."
V=${1:-}
if ! [[ "$V" =~ ^[0-9]+\.[0-9]+(\.[0-9]+)?$ ]]; then
  echo "usage: make version V=<major.minor[.patch]>   (current: $(cat VERSION), build $(cat BUILD))"; exit 1
fi
echo "$V" > VERSION
echo $(( $(cat BUILD) + 1 )) > BUILD
python3 make_xcodeproj.py >/dev/null
grep -q "^## v$V" CHANGELOG.md || echo "Remember to add a '## v$V' section to CHANGELOG.md."
echo "Version $V (build $(cat BUILD)). After committing: git tag -a v$V -m 'Card Locker v$V' && git push --follow-tags"
