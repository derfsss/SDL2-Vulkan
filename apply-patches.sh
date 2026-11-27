#!/bin/sh
# Copies the pinned SDL submodule to a build tree and applies patches/ there.
#
# Usage: ./apply-patches.sh [dest]      (default: build/SDL)
#
# The build tree is a git repository of its own: the submodule's tree is its
# first commit and each patch is a commit on top, so "git log" and "git diff"
# work there. The submodule itself is never modified.
set -eu

here=$(cd "$(dirname "$0")" && pwd)
dest=${1:-$here/build/SDL}

if [ ! -f "$here/SDL/Makefile.amigaos4" ]; then
    echo "The SDL submodule is missing: run 'git submodule update --init' first." >&2
    exit 1
fi

rm -rf "$dest"
mkdir -p "$dest"
git -C "$here/SDL" -c core.autocrlf=false archive HEAD | tar -x -C "$dest"

base=$(git -C "$here/SDL" rev-parse HEAD)
g() { git -C "$dest" -c core.autocrlf=false -c core.fileMode=false -c user.name=apply-patches -c user.email=apply-patches@localhost "$@"; }
g init -q
g add -A
g commit -q -m "AmigaPorts/SDL $base"
g am -q --keep-cr "$here"/patches/*.patch

echo "Patched tree: $dest"
g log --oneline "HEAD~$(ls "$here"/patches/*.patch | wc -l)..HEAD"
