#!/usr/bin/env bash
set -euo pipefail

# Tags, builds DMG, pushes tag, and creates GitHub Release with DMG attached.
# Usage: ./scripts/release.sh v1.0.0

VERSION="${1:?usage: $0 vX.Y.Z}"
[[ "$VERSION" =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "Tag must be vX.Y.Z"; exit 1; }

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT_DIR"

command -v gh >/dev/null || { echo "gh CLI missing — brew install gh"; exit 1; }
gh auth status >/dev/null 2>&1 || { echo "gh not authed — run: gh auth login"; exit 1; }

[[ -z "$(git status --porcelain)" ]] || { echo "Working tree dirty. Commit/stash first."; exit 1; }

if git rev-parse "$VERSION" >/dev/null 2>&1; then
  echo "Tag $VERSION already exists locally"; exit 1
fi

echo "==> Build DMG for $VERSION"
./scripts/build-dmg.sh "$VERSION"

DMG_PATH="dist/QuickGPT-${VERSION}.dmg"
[[ -f "$DMG_PATH" ]] || { echo "DMG missing: $DMG_PATH"; exit 1; }

echo "==> git tag $VERSION"
git tag -a "$VERSION" -m "Release $VERSION"

echo "==> git push origin $VERSION"
git push origin "$VERSION"

echo "==> gh release create $VERSION"
gh release create "$VERSION" "$DMG_PATH" \
  --title "$VERSION" \
  --notes "QuickGPT $VERSION

**Install**: download \`QuickGPT-${VERSION}.dmg\`, open, drag QuickGPT to Applications.

**First launch** (unsigned build): right-click the app → Open → confirm. Or run:
\`xattr -dr com.apple.quarantine /Applications/QuickGPT.app\`"

echo ""
echo "Released: $(gh release view "$VERSION" --json url -q .url)"
