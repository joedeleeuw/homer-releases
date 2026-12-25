#!/bin/sh
set -eu

die() { printf '%s\n' "$1" >&2; exit 1; }
[ "$(uname -s)-$(uname -m)" = Linux-x86_64 ] || die 'Homer for Linux needs an x86_64 computer.'
feed=$(curl -fsSL https://raw.githubusercontent.com/joedeleeuw/homer-releases/main/desktop.json)
archive=$(printf '%s' "$feed" | sed -n 's/.*"linux":"\([^"]*\)".*/\1/p')
[ -n "$archive" ] || die 'Homer could not find its newest version.'
data=${XDG_DATA_HOME:-$HOME/.local/share}
root=$data/homer/desktop
release=$root/releases/$(basename "$(dirname "$archive")")

mkdir -p "$root/releases" "$data/applications" "$data/icons/hicolor/512x512/apps"
staging=$(mktemp -d "$root/.staging-XXXXXXXX")
trap 'rm -rf "$staging"' EXIT
if [ ! -d "$release" ]; then
  curl -fsSL "$archive" -o "$staging/homer.tar.gz"
  mkdir "$staging/homer"
  tar -xzf "$staging/homer.tar.gz" -C "$staging/homer"
  mv "$staging/homer" "$release"
fi
ln -s "$release" "$staging/current"
mv -fT "$staging/current" "$root/current"

cp "$release/homer.png" "$data/icons/hicolor/512x512/apps/homer.png"
cat > "$data/applications/homer.desktop" <<ENTRY
[Desktop Entry]
Type=Application
Name=Homer
Exec="$root/current/Homer" %u
Icon=homer
StartupWMClass=homer
MimeType=x-scheme-handler/homer;
ENTRY
xdg-mime default homer.desktop x-scheme-handler/homer

for old in "$root"/releases/*; do
  [ "$old" = "$release" ] || readlink /proc/[0-9]*/exe | grep -q "^$old/" || rm -rf "$old"
done
echo 'Homer is installed.'
