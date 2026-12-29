#!/bin/bash
# Installs VibeGen Visuals on a Mac: gets the newest version, checks that it arrived whole, and puts it into Applications.
# curl -fsSL https://raw.githubusercontent.com/imrishabhchauhan/vibegen-visuals-releases/main/install.sh | bash
main() {
  set -euo pipefail
  local from="${VIBEGEN_FROM:-https://github.com/imrishabhchauhan/vibegen-visuals-releases/releases/latest/download}" name="VibeGen Visuals" to="/Applications"
  stop() { echo "$1" >&2; exit 1; }
  [ "$(uname -s)" = Darwin ] || stop "This line is for a Mac. For Windows use the other one."
  [ "$(sysctl -n hw.optional.arm64 2>/dev/null || echo 0)" = 1 ] || stop "$name needs a Mac with an Apple chip (M1 or newer)."
  [ -w "$to" ] || { to="$HOME/Applications"; mkdir -p "$to"; }
  if pgrep -f "$to/$name.app/Contents/MacOS/" > /dev/null; then stop "$name is open. Close it first, then run this line again."; fi
  # Not "local": the clean-up at the end must still know it.
  work="$(mktemp -d)"; trap 'rm -rf "$work"' EXIT
  echo "Looking for the newest version..."
  curl -fsSL "$from/latest-mac.yml" -o "$work/list" || stop "The newest version could not be found. Check your internet and try again."
  local file sum
  file="$(awk '$1=="-" && $2=="url:" && $3 ~ /\.zip$/ {print $3; exit}' "$work/list")"
  sum="$(awk '$1=="-" && $2=="url:" {zip = $3 ~ /\.zip$/} zip && $1=="sha512:" {print $2; exit}' "$work/list")"
  [[ "$file" =~ ^[A-Za-z0-9._-]+$ && -n "$sum" ]] || stop "The list of versions is damaged. Try again later."
  echo "Getting $name (about 130 MB)..."
  curl -fL --progress-bar "$from/$file" -o "$work/app.zip" || stop "The download stopped. Check your internet and try again."
  [ "$(openssl dgst -sha512 -binary "$work/app.zip" | openssl base64 -A)" = "$sum" ] || stop "The file did not arrive whole. Run this line again."
  ditto -x -k "$work/app.zip" "$work/app"
  codesign --verify --deep --strict "$work/app/$name.app" || stop "The app did not arrive whole. Run this line again."
  # The designs are in another folder, so they stay.
  rm -rf "${to:?}/$name.app"; mv "$work/app/$name.app" "$to/"
  echo "Done. $name is in $to."
  [ -n "${VIBEGEN_NO_START:-}" ] || open "$to/$name.app"
}
main
