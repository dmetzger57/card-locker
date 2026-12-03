#!/bin/bash
# Fails when the Xcode project's version/build don't match VERSION/BUILD (run make project).
set -euo pipefail
cd "$(dirname "$0")/.."
V=$(cat VERSION); B=$(cat BUILD)
P=CardLocker.xcodeproj/project.pbxproj
grep -q "MARKETING_VERSION = $V;" $P || { echo "Xcode project version isn't $V: run make project"; exit 1; }
grep -q "CURRENT_PROJECT_VERSION = $B;" $P || { echo "Xcode project build isn't $B: run make project"; exit 1; }
grep -q "^## v$V" CHANGELOG.md || { echo "CHANGELOG.md has no '## v$V' section"; exit 1; }
echo "Version $V (build $B) is consistent."
