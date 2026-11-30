#!/usr/bin/env bash
set -euo pipefail
version=$1
tag="v$version"
mkdir -p output/release
package="output/release/IslandKit-$version-LiveContainer.ipa"
if [[ "$version" == 0.1.1 ]]; then
  git fetch --no-tags origin refs/heads/distribution/v0.1.1
  git show FETCH_HEAD:IslandKit-0.1.1.ipa > "$package"
  echo "e7c55710d9b9f94ff7c2296012fee27b3dd049778c08f8a95dbf7452011d6b14  $package" | sha256sum -c -
else
  cp output/IslandKit.ipa "$package"
fi
cp "$package" "output/release/IslandKit-$version-SideStore.ipa"
(cd output/release && sha256sum *.ipa > SHA256SUMS.txt)
if ! gh release view "$tag" >/dev/null 2>&1; then
  gh release create "$tag" --verify-tag --draft --title "森屿 · IslandKit $tag" --notes-file "releases/$tag.md"
fi
# Resume partial uploads without replacing already-published downloads.
for asset in output/release/*; do
  name=${asset##*/}
  if gh release view "$tag" --json assets --jq '.assets[].name' | grep -Fxq "$name"; then
    tmp=$(mktemp -d)
    gh release download "$tag" --pattern "$name" --dir "$tmp"
    cmp "$asset" "$tmp/$name"
  else
    gh release upload "$tag" "$asset"
  fi
done
gh release edit "$tag" --draft=false
