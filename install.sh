#!/usr/bin/env bash
# Fetches Ladybird at the pinned commit, applies the GNOME patches and builds it.
#   LADYBIRD_DIR=/path  use (or create) a Ladybird checkout there instead of ./ladybird
#   PREFIX=/path        where the launcher goes (default: ~/.local)
#   SKIP_BUILD=1        fetch and patch only
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
. "$here/common.sh"

pin=$(cat "$PIN_FILE")

if [ ! -d "$LADYBIRD_DIR/.git" ]; then
    git init --quiet "$LADYBIRD_DIR"
    lb remote add origin https://github.com/LadybirdBrowser/ladybird.git
fi
require_clean_tree

echo "Fetching Ladybird at $pin"
lb fetch --quiet --depth 1 origin "$pin"

# A branch from an earlier install is kept aside rather than thrown away.
if lb rev-parse --quiet --verify "refs/heads/$BRANCH" >/dev/null; then
    lb branch --quiet --force "$BRANCH-previous" "$BRANCH"
fi
lb switch --quiet --force-create "$BRANCH" "$pin"

echo "Applying patches"
apply_patches || { lb am --abort; die "the patches do not apply to $pin; UPSTREAM_COMMIT and patches/ are out of step"; }

if [ -z "${SKIP_BUILD:-}" ]; then
    echo "Building (the first build takes a long while)"
    build
fi

prefix=${PREFIX:-$HOME/.local}
mkdir -p "$prefix/bin" "$prefix/share/applications"
cat > "$prefix/bin/ladybird-gnome" <<LAUNCHER
#!/bin/sh
exec "$LADYBIRD_DIR/Build/release/bin/Ladybird" "\$@"
LAUNCHER
chmod +x "$prefix/bin/ladybird-gnome"
cat > "$prefix/share/applications/ladybird-gnome.desktop" <<DESKTOP
[Desktop Entry]
Type=Application
Name=Ladybird (GNOME)
Exec=$prefix/bin/ladybird-gnome %U
Icon=$LADYBIRD_DIR/UI/Icons/ladybird.png
Categories=Network;WebBrowser;
StartupWMClass=org.ladybird.Ladybird
DESKTOP

echo "Done. Start it with: $prefix/bin/ladybird-gnome"
