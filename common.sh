# Shared by install.sh and update.sh. Override any of these from the environment, or in config.local next to this file.
# NB: The environment wins over config.local, which wins over the default.
environment_ladybird_dir=${LADYBIRD_DIR:-}
[ -f "$here/config.local" ] && . "$here/config.local"
LADYBIRD_DIR=${environment_ladybird_dir:-${LADYBIRD_DIR:-$here/ladybird}}
BRANCH=gnome
# The command that builds Ladybird, run in its checkout.
BUILD=${BUILD:-./Meta/ladybird.py build}
PIN_FILE=$here/UPSTREAM_COMMIT

# git am needs a committer; use the user's own, or a stand-in where none is configured.
export GIT_COMMITTER_NAME=${GIT_COMMITTER_NAME:-$(git config user.name || echo ladybird-gnome-theme)}
export GIT_COMMITTER_EMAIL=${GIT_COMMITTER_EMAIL:-$(git config user.email || echo ladybird-gnome-theme@localhost)}

lb() { git -C "$LADYBIRD_DIR" "$@"; }

die() { echo "error: $*" >&2; exit 1; }

require_clean_tree() {
    [ -z "$(lb status --porcelain --untracked-files=no)" ] \
        || die "$LADYBIRD_DIR has uncommitted changes; commit or stash them first"
}

apply_patches() { lb am --quiet --3way "$here"/patches/*.patch; }

build() { (cd "$LADYBIRD_DIR" && $BUILD); }
