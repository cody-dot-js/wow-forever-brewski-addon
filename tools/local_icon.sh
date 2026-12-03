#!/bin/sh
# Puts your own picture in Media/beer.tga, only on this machine. Git then
# ignores the change, so a commit does not take it and a `git pull` keeps it.
# The picture fits in 64x64 on the amber background of the default icon.
# Needs magick (ImageMagick).
#
# Usage: tools/local_icon.sh <picture>    use your picture
#        tools/local_icon.sh --reset      go back to the default icon
#
# If a `git pull` stops because Media/beer.tga changed, run --reset, pull,
# then run this script with your picture again.
set -eu

cd "$(dirname "$0")/.."
[ $# -eq 1 ] || { echo "Usage: tools/local_icon.sh <picture> | --reset" >&2; exit 1; }

if [ "$1" = "--reset" ]; then
  git update-index --no-skip-worktree Media/beer.tga
  git checkout -- Media/beer.tga
  echo "Media/beer.tga is the default icon again. Start the game again to see it."
  exit 0
fi

[ -f "$1" ] || { echo "No file: $1" >&2; exit 1; }
magick "$1" -resize 64x64 -background '#d98a1c' -gravity center -extent 64x64 -flatten \
  -alpha set -define tga:compression=none -type TrueColorAlpha Media/beer.tga
git update-index --skip-worktree Media/beer.tga
echo "Media/beer.tga is your picture now, only on this machine. Start the game again to see it."
