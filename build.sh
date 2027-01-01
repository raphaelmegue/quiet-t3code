#!/usr/bin/env bash
# T3 Code's official interface, at the installed app's version, plus Quiet (./quiet/quiet.patch).
# The app, the server and their updates are not touched.
#   ./build.sh            builds ./dist
#   FORCE=1 ./build.sh    discards what was changed in ./src without going through ./save.sh
set -euo pipefail
root="$(cd "$(dirname "$0")" && pwd)"
src="$root/src"
app="${T3_APP:-/Applications/T3 Code (Beta).app}"
version="$(defaults read "$app/Contents/Info" CFBundleShortVersionString)"
tag="v$version"
made="$(cat "$root/quiet/version")" # the T3 Code version quiet.patch was written for
official=https://github.com/pingdotgg/t3code.git

# On failure, an interface built for an older version doesn't stay on a newer app:
# it is set aside, and T3 Code uses the official one at the next launch.
on_exit() {
  local status=$?
  if ((status != 0)) && [[ -d "$root/dist" && "$(cat "$root/built" 2>/dev/null)" != "$tag" ]]; then
    rm -rf "$root/dist.old"
    mv "$root/dist" "$root/dist.old"
    echo "Old interface set aside: T3 Code will use the official one at the next launch." >&2
  fi
  exit "$status"
}
trap on_exit EXIT

[[ -d "$src/.git" ]] || git clone --quiet --depth 1 --branch "$tag" "$official" "$src"
# Both versions: --3way needs the original files the patch was written for.
for t in "$tag" "$made"; do
  git -C "$src" cat-file -e "$t^{commit}" 2>/dev/null || git -C "$src" fetch --quiet --depth 1 "$official" "refs/tags/$t:refs/tags/$t"
done

# The content of src, conflicts and new files included, without touching its index.
snapshot() (
  export GIT_INDEX_FILE="$src/.git/quiet-index"
  cp "$src/.git/index" "$GIT_INDEX_FILE"
  git -C "$src" add -A apps packages
  git -C "$src" write-tree
)
# src goes back to the official state at every build: refuse if it holds work that save.sh hasn't picked up.
if [[ "${FORCE:-0}" != 1 && -f "$src/.git/quiet-tree" ]]; then
  git -C "$src" diff --quiet "$(cat "$src/.git/quiet-tree")" "$(snapshot)" -- apps packages ||
    { echo "./src was changed since the last build. To keep it: ./save.sh. To discard it: FORCE=1." >&2; exit 1; }
fi
rm -f "$src/.git/quiet-tree"
git -C "$src" checkout --quiet --force --detach "$tag"
git -C "$src" clean -qfd apps packages
echo "$tag" >"$src/.git/quiet-tag" # for save.sh

# Translations of what Quiet adds. The official ones win on shared keys.
for f in "$src"/apps/web/src/i18n/translations/*.json; do
  jq --arg lang "$(basename "$f" .json)" --slurpfile quiet "$root/quiet/translations.json" '$quiet[0][$lang] + .' "$f" >"$f.tmp"
  mv "$f.tmp" "$f"
done

# If Quiet no longer fits the app's version, stop without replacing anything.
patch="$root/quiet/quiet.patch"
git hash-object "$patch" >"$src/.git/quiet-patch" # for save.sh
git -C "$src" add -A apps packages # --3way wants an index that matches the files
git -C "$src" apply --3way "$patch" ||
  { snapshot >"$src/.git/quiet-tree"; echo "Quiet does not apply to $tag (it was made for $made)." >&2; exit 1; }
snapshot >"$src/.git/quiet-tree"

# The exact Node version the source asks for, kept here and verified, without touching yours.
want="$(jq -r .engines.node "$src/package.json")"
if [[ "$(node -v 2>/dev/null)" != "v$want" ]]; then
  arch="$([[ "$(uname -m)" == arm64 ]] && echo arm64 || echo x64)"
  name="node-v$want-darwin-$arch"
  if [[ ! -x "$root/.node/$name/bin/node" ]]; then
    mkdir -p "$root/.node"
    (
      cd "$root/.node"
      curl -fsSLO "https://nodejs.org/dist/v$want/$name.tar.gz"
      curl -fsSL "https://nodejs.org/dist/v$want/SHASUMS256.txt" | grep " $name.tar.gz\$" | shasum -a 256 -c -
      tar -xzf "$name.tar.gz"
      rm "$name.tar.gz"
    )
  fi
  export PATH="$root/.node/$name/bin:$PATH"
fi

pnpm="$(jq -r .packageManager "$src/package.json")"
pnpm="${pnpm%%+*}"
export COREPACK_ENABLE_DOWNLOAD_PROMPT=0 CI=true APP_VERSION="$version"
export PLAYWRIGHT_BROWSERS_PATH="$root/.browsers"
cd "$src"
npx -y "$pnpm" install --frozen-lockfile --filter . --filter "@t3tools/web..."

# Tests must pass before the interface is replaced.
playwright="$(find node_modules/.pnpm -maxdepth 4 -path '*node_modules/playwright/cli.js' | head -1)"
node "$playwright" install chromium-headless-shell
# The sidebar's, and those of every file Quiet touches. One by one: a folder filter ignores case and pulled in others.
touched="$(sed -n 's|^+++ b/||p' "$patch" | sed 's/[.].*//' | sort -u)"
tests=()
while IFS= read -r t; do
  if [[ "$t" == apps/web/src/components/sidebar/* ]] || grep -qxF -- "${t%%.*}" <<<"$touched"; then tests+=("$t"); fi
done < <(git ls-files -- apps/web/src packages/client-runtime/src | grep -E '[.]test[.]tsx?$')
# Four files at a time: with one per core on a busy Mac, test timeouts blow.
export VITEST_MAX_WORKERS="${VITEST_MAX_WORKERS:-4}"
# Except one official test that presses Ctrl+Home: on a Mac, that shortcut doesn't go to the top of the file.
node_modules/.bin/vp test run --retry=2 -t '^(?!.*mixed line endings reloaded from disk)' "${tests[@]}"

# Your own settings (see the README). After the tests, which must not depend on them.
if [[ -f "$root/local.env" ]]; then
  set -a
  source "$root/local.env"
  set +a
  node -e 'new RegExp(process.env.VITE_QUIET_IGNORED_LINES ?? "", "iu")'
fi
npx -y "$pnpm" --filter @t3tools/web build

rm -rf "$root/dist.new"
cp -R apps/web/dist "$root/dist.new"
find "$root/dist.new" -name '*.map' -delete
rm -rf "$root/dist"
mv "$root/dist.new" "$root/dist"
echo "$tag" >"$root/built"
echo "Ready: $root/dist ($tag + Quiet)"
