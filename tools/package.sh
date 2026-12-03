#!/bin/sh
# Builds the release zip: dist/Brewski-<version>.zip, with one top folder
# `Brewski` that holds only the files the game needs. Tests, tools, and docs
# stay out (see .gitattributes). The zip comes from the last commit, not from
# the working tree.
#
# Usage: tools/package.sh
set -eu

cd "$(dirname "$0")/.."
version=$(sed -n 's/^## Version: *//p' Brewski.toc | tr -d '\r')
[ -n "$version" ] || { echo "No '## Version:' line in Brewski.toc" >&2; exit 1; }

zip="dist/Brewski-$version.zip"
mkdir -p dist
rm -f "$zip"
git archive --format=zip --prefix=Brewski/ -o "$zip" HEAD

# Validate the zip: the exact file list, and each file the .toc loads.
expected="Brewski/
Brewski/Core.lua
Brewski/LICENSE
Brewski/Media/
Brewski/Media/beer.tga
Brewski/Options.lua
Brewski/README.md
Brewski/Brewski.lua
Brewski/Brewski.toc"
actual=$(unzip -Z1 "$zip" | LC_ALL=C sort)
if [ "$actual" != "$(printf '%s\n' "$expected" | LC_ALL=C sort)" ]; then
  echo "Unexpected files in $zip:" >&2
  echo "$actual" >&2
  exit 1
fi
for file in $(grep -v '^##' Brewski.toc | tr -d '\r' | grep -v '^$'); do
  echo "$actual" | grep -qx "Brewski/$file" || { echo "$file is in Brewski.toc but not in $zip" >&2; exit 1; }
done

echo "$zip ($(wc -c < "$zip" | tr -d ' ') bytes)"
