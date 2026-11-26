#!/usr/bin/env bash
# Moves the patches to the newest Ladybird. The working build is only replaced once the new one builds.
#   ./update.sh           fetch the newest Ladybird, apply the patches, build, and re-pin
#   ./update.sh --check   only report whether the patches still apply to the newest Ladybird
#   ./update.sh --adopt   after resolving a conflict by hand: build the current checkout and re-pin to it
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
. "$here/common.sh"

mode=${1:-}
[ -d "$LADYBIRD_DIR/.git" ] || die "no Ladybird checkout at $LADYBIRD_DIR; run install.sh first"
require_clean_tree

# Writes the new pin and regenerates patches/ from the branch.
repin() {
    local base=$1
    echo "$base" > "$PIN_FILE"
    rm -f "$here"/patches/*.patch
    lb format-patch --quiet --output-directory "$here/patches" "$base..$BRANCH"
    echo "Now on Ladybird $base. Commit UPSTREAM_COMMIT and patches/ in $here."
}

# Builds the checked-out commit; on failure goes back to the branch and rebuilds that.
build_or_restore() {
    build && return 0
    echo "The build failed; going back to the previous version" >&2
    lb switch --quiet "$BRANCH"
    build
    return 1
}

if [ "$mode" = --adopt ]; then
    [ "$(lb branch --show-current)" = update ] || die "expected to be on the 'update' branch left by a failed update"
    base=$(lb rev-parse "HEAD~$(ls "$here"/patches/*.patch | wc -l)")
    build_or_restore || die "the resolved patches do not build"
    lb branch --quiet --force "$BRANCH" update
    lb switch --quiet "$BRANCH"
    lb branch --quiet --delete --force update
    repin "$base"
    exit 0
fi

echo "Fetching the newest Ladybird"
lb fetch --quiet --depth 1 origin master
new=$(lb rev-parse FETCH_HEAD)
if [ "$new" = "$(cat "$PIN_FILE")" ]; then
    echo "Already on the newest Ladybird ($new)"
    exit 0
fi

# The check applies the patches to an index of its own, so the checkout and its build are left alone.
if [ "$mode" = --check ]; then
    index=$(mktemp)
    trap 'rm -f "$index"' EXIT
    GIT_INDEX_FILE=$index lb read-tree "$new"
    for patch in "$here"/patches/*.patch; do
        GIT_INDEX_FILE=$index lb apply --cached --3way "$patch" 2>/dev/null \
            || die "the patches do not apply to Ladybird $new; run ./update.sh for the steps to resolve it"
    done
    echo "The patches apply cleanly to Ladybird $new (not built)"
    exit 0
fi

lb switch --quiet --force-create update "$new"
if ! apply_patches; then
    lb am --abort
    lb switch --quiet "$BRANCH"
    lb branch --quiet --delete --force update
    cat >&2 <<HELP
The patches do not apply to Ladybird $new. Nothing was changed; the current build still works.
To resolve it by hand:
  cd $LADYBIRD_DIR
  git switch -C update $new
  git am --3way $here/patches/*.patch    # fix the conflicts, git add, git am --continue
  $here/update.sh --adopt
HELP
    exit 1
fi

build_or_restore || { lb branch --quiet --delete --force update; die "Ladybird $new does not build with the patches; still on the previous version"; }
lb branch --quiet --force "$BRANCH-previous" "$BRANCH"
lb branch --quiet --force "$BRANCH" update
lb switch --quiet "$BRANCH"
lb branch --quiet --delete --force update
repin "$new"
