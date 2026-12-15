#!/usr/bin/env bash
# Run from the repository root after testing and exporting the Android build.
set -euo pipefail
repo=jpcpais01/legends-unbound-
apk=${1:-../build/LegendsUnbound.apk}
file=LegendsUnbound.apk
branch=android-apk
source=$(git rev-parse HEAD)
version=$(sed -nE 's|^version/name="([0-9]+\.[0-9]+\.[0-9]+)"$|\1|p' export_presets.cfg)
[[ -n "$version" && -z "$(git status --porcelain)" ]] || { echo "Commit the version and project before publishing." >&2; exit 1; }
# The update screen compares the version baked into project.godot against
# the published tag. A mismatch would keep offering the same update.
grep -Fxq "config/version=\"$version\"" project.godot || { echo "Match the game version to the Android version." >&2; exit 1; }
tag=v$version
[[ $(git ls-remote origin refs/heads/main | cut -f1) == "$source" ]] || { echo "Push this commit to main first." >&2; exit 1; }
[[ -z $(git ls-remote origin "refs/tags/$tag") ]] || { echo "Tag $tag already exists. Bump the Android version." >&2; exit 1; }
package=$(aapt dump badging "$apk" | sed -n '1p')
[[ $package == "package: name='com.legendsunbound.game' "*"versionName='$version'"* ]] || { echo "Unexpected APK package or version." >&2; exit 1; }
apksigner verify "$apk"
zipalign -c -P 16 4 "$apk"
digest=$(sha256sum "$apk" | cut -d' ' -f1)

# Keep the signed build accessible at a stable URL independently of Actions.
# Use plumbing commands so no checkout or index changes are needed.
parents=()
if [[ -n $(git ls-remote origin "refs/heads/$branch") ]]; then
  git fetch --no-tags origin "refs/heads/$branch"
  parents=(-p "$(git rev-parse FETCH_HEAD)")
fi
blob=$(git hash-object -w "$apk")
tree=$(printf '100644 blob %s\t%s\n' "$blob" "$file" | git mktree)
commit=$(git commit-tree "$tree" "${parents[@]}" -m "Android $tag from $source")
git push origin "$commit:refs/heads/$branch"
gh release create "$tag" --repo "$repo" --target "$source" --latest \
  --title "Infinite Kingdom $tag · Android" --notes-file - <<NOTES
**[Download Infinite Kingdom for Android](https://raw.githubusercontent.com/$repo/$commit/$file)**

Open the APK on an ARM64 Android phone running Android 7.0 or later. This is a debug-signed test build.

APK commit $commit
SHA-256 $digest
NOTES
