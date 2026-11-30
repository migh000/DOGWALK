#!/usr/bin/env bash
# Print the version of a build that is not a release: the 12-character hash of
# HEAD, with "-dirty" when the working tree differs from it.
#
#   scripts/version.sh                  print that version
#   scripts/version.sh --write          print it and write it into config/version
#   scripts/version.sh --write vX.Y.Z   write the given version (a release build)
#
# The write changes project.godot in the working copy only; never commit it.
set -euo pipefail
cd "$(dirname "$0")/.."

write=false
version=""
case "${1:-}" in
"") ;;
--write)
	write=true
	version="${2:-}"
	;;
*)
	echo "usage: scripts/version.sh [--write [version]]" >&2
	exit 2
	;;
esac

if [ -z "$version" ]; then
	version=$(git rev-parse --short=12 HEAD)
	# Read before writing, so the write itself never makes a build dirty.
	if [ -n "$(git status --porcelain)" ]; then
		version="$version-dirty"
	fi
fi

if $write; then
	if ! grep -q '^config/version=' project.godot; then
		echo "version: project.godot has no config/version line" >&2
		exit 1
	fi
	sed -i.bak "s|^config/version=.*|config/version=\"$version\"|" project.godot
	rm -f project.godot.bak
fi
echo "$version"
