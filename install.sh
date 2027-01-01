#!/usr/bin/env bash
# Builds the interface, then installs the theme.
#   ./install.sh            everything
#   ./install.sh --theme    the theme alone (a few seconds, after editing quiet/quiet.css)
set -euo pipefail
root="$(cd "$(dirname "$0")" && pwd)"
stop() { echo "$*" >&2; exit 1; }

[[ "$(uname)" == Darwin ]] || stop "This only works on a Mac."
app="${T3_APP:-/Applications/T3 Code (Beta).app}"
[[ -d "$app" ]] || stop "T3 Code was not found at $app. If it is elsewhere: T3_APP=\"/path/to/T3 Code.app\" ./install.sh"
for tool in git jq curl; do
  command -v "$tool" >/dev/null || stop "$tool is missing. Git: xcode-select --install. Others: brew install $tool"
done
home="${T3CODE_HOME:-$HOME/.t3}/userdata"
[[ -s "$home/environment-id" ]] || stop "Open T3 Code once, then run this again."

if [[ "${1:-}" != --theme ]]; then
  free="$(df -g "$root" | awk 'NR==2 {print $4}')"
  [[ -d "$root/src" ]] || ((free >= 5)) || stop "5 GB of free space needed, $free left."
  "$root/build.sh"
fi

# The CSS recognizes this Mac's chats by its id.
theme="$home/themes/quiet.json"
mkdir -p "$home/themes"
new="$(mktemp "$home/themes/.quiet.XXXXXX")"
trap 'rm -f "$new"' EXIT
jq --rawfile css "$root/quiet/quiet.css" --rawfile id "$home/environment-id" \
  '.css = ($css | gsub("__ENVIRONMENT_ID__"; $id | gsub("\\s"; "")))' "$root/quiet/quiet.theme.json" >"$new"
# T3 Code rejects a theme whose CSS is over 100,000 characters.
size="$(jq '.css | length' "$new")"
((size <= 100000)) || stop "The theme CSS is $size characters long, T3 Code accepts 100,000."
chmod 644 "$new"
if cmp -s "$new" "$theme"; then
  echo "Theme already up to date."
else
  [[ ! -f "$theme" ]] || cp "$theme" "$root/quiet.theme.previous.json"
  mv "$new" "$theme"
  echo "Theme installed: $theme"
fi
[[ "${1:-}" == --theme ]] || cat <<EOF

In T3 Code, the first time only:
  1. View → Use Custom Frontend… → choose $root/dist
  2. Settings → Appearance → Quiet theme
EOF
