#!/usr/bin/env bash
# Rewrites Quiet's code and translations (quiet/quiet.patch, quiet/translations.json) from what was changed in ./src since the last build.sh.
set -euo pipefail
root="$(cd "$(dirname "$0")" && pwd)"
src="$root/src"
[[ -s "$src/.git/quiet-tag" ]] || { echo "Run ./build.sh first." >&2; exit 1; }
tag="$(cat "$src/.git/quiet-tag")"
i18n=apps/web/src/i18n/translations
patch="$root/quiet/quiet.patch"
# Another Quiet, pulled since: saving would erase it.
[[ "$(git hash-object "$patch")" == "$(cat "$src/.git/quiet-patch")" ]] ||
  { echo "quiet/quiet.patch changed since ./src was built. Keep your work elsewhere (git -C src diff $tag), then FORCE=1 ./build.sh and redo it." >&2; exit 1; }
# After a conflict: every file involved must be resolved before it is picked up.
git -C "$src" ls-files --unmerged | cut -f2 | sort -u | while IFS= read -r f; do
  ! grep -qE '^(<<<<<<<|>>>>>>>) ' "$src/$f" || { echo "Conflict to resolve: $src/$f" >&2; exit 1; }
done
left="$(find "$src/apps" "$src/packages" -name node_modules -prune -o -name '*.rej' -print)"
[[ -z "$left" ]] || { printf 'Redo by hand, then delete:\n%s\n' "$left" >&2; exit 1; }
# body:has(x) y, div:has(> x) > y: the browser restyles the whole page at every small change, and nothing is smooth anymore.
slow="$({ git -C "$src" diff "$tag" -- ':(glob)apps/web/src/**/*.css' | sed -n 's/^+//p'; cat "$root/quiet/quiet.css"; } |
  perl -0777 -ne 's{/\*.*?\*/}{}gs; while (/^\s*(?:[^{}&\n]*,\s*)?((?:body|html|main|div|section|ul|li)?:has(\((?:[^()]|(?2))*\))\s*[>+~]?\s*[\w.\[#*:][^{;]*)\{/gm) { print "$1\n" }')"
[[ -z "$slow" ]] || { printf 'Put a class or an attribute in front of :has(), or nothing after it:\n%s\n' "$slow" >&2; exit 1; }
git -C "$src" add -A apps packages
tree="$(git -C "$src" write-tree)"
# Options set here so the patch doesn't depend on your Git configuration.
git -C "$src" diff --full-index --binary --no-renames --no-ext-diff --no-textconv --no-color --src-prefix=a/ --dst-prefix=b/ "$tag" "$tree" -- \
  apps packages ":(exclude)$i18n" >"$patch.new"
[[ -s "$patch.new" ]] || { rm "$patch.new"; echo "No difference: ./src does not contain Quiet." >&2; exit 1; }
# Say it when a file leaves the patch: after a version change, that is often a part of Quiet left behind.
gone="$(comm -23 <(grep '^diff --git ' "$patch" | sort) <(grep '^diff --git ' "$patch.new" | sort) | sed 's|^.* b/||')"
[[ -z "$gone" ]] || printf 'No longer changed by Quiet, is that intended?\n%s\n' "$gone"
# Translations: only the keys that T3 Code doesn't have.
for f in "$src/$i18n"/*.json; do
  git -C "$src" show "$tag:$i18n/$(basename "$f")" | jq --arg lang "$(basename "$f" .json)" --slurpfile mine "$f" \
    '. as $theirs | {($lang): ($mine[0] | with_entries(select(.key as $k | $theirs | has($k) | not)))}'
done | jq -s add >"$root/quiet/translations.json.new"
mv "$root/quiet/translations.json.new" "$root/quiet/translations.json"
mv "$patch.new" "$patch"
git hash-object "$patch" >"$src/.git/quiet-patch"
echo "$tag" >"$root/quiet/version"
echo "$tree" >"$src/.git/quiet-tree" # build.sh can now reset src
git -C "$root" diff --stat -- quiet
echo "Check it with ./install.sh (tests included), then commit."
