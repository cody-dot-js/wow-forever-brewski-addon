#!/bin/sh
# Builds Media/beer.tga (64x64, 32-bit, no compression) from tools/beer.svg.
# Needs rsvg-convert (librsvg) and magick (ImageMagick).
#
# Usage: tools/build_icon.sh
set -eu

cd "$(dirname "$0")/.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
rsvg-convert -w 256 -h 256 tools/beer.svg -o "$tmp/beer256.png"
magick "$tmp/beer256.png" -filter Lanczos -resize 64x64 "$tmp/beer64.png"
magick "$tmp/beer64.png" -define tga:compression=none -type TrueColorAlpha Media/beer.tga
echo "Media/beer.tga"
