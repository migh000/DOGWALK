#!/usr/bin/env bash
# Make the throwaway copy the web build exports from: scripts/web/make-copy.sh [DEST]
#
# Copies the tracked files of this checkout to DEST (a new temp folder when left out;
# DEST must be outside the checkout and must not exist yet), then applies the cuts in
# scripts/web/profile.json to the copy only:
#   - images larger than texture_max_size px on a side are downscaled (Godot's Image), except
#     an image imported as anything but a plain 2D texture (a 3D LUT, an array),
#   - music under music_dirs is re-coded as Vorbis at a lower sample rate (ffmpeg),
#   - files matching drop_globs are removed (none today: the credits script preloads its video).
# Prints the asset size (measure_dirs) of the checkout and of the copy, and fails when
# the copy is larger than max_ratio of the checkout or when the checkout changed.
# Needs Godot 4.4.1 (GODOT, or godot on PATH), ffmpeg (FFMPEG, or ffmpeg on PATH)
# and python3.
set -euo pipefail
cd "$(dirname "$0")/../.."
root=$(pwd)
GODOT="${GODOT:-godot}"
FFMPEG="${FFMPEG:-ffmpeg}"
profile="$root/scripts/web/profile.json"

if [ $# -gt 1 ]; then
	echo "usage: scripts/web/make-copy.sh [DEST]" >&2
	exit 2
fi
if [ $# -eq 1 ]; then
	dest="$1"
else
	dest="$(mktemp -d)/dogwalk-web"
fi
if [ -e "$dest" ]; then
	echo "FAIL: $dest exists; give a new folder" >&2
	exit 2
fi
mkdir -p "$dest"
dest=$(cd "$dest" && pwd)
case "$dest/" in
"$root"/*)
	rmdir "$dest"
	echo "FAIL: DEST must be outside the checkout" >&2
	exit 2
	;;
esac
command -v "$FFMPEG" >/dev/null || { echo "FAIL: ffmpeg not found (set FFMPEG)" >&2; exit 1; }
command -v "$GODOT" >/dev/null || [ -x "$GODOT" ] || { echo "FAIL: Godot not found (set GODOT)" >&2; exit 1; }

before=$(git status --porcelain)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

# 1. The copy: tracked files only, as they are in the working tree.
git ls-files -z | tar --null -T - -cf - | tar -xf - -C "$dest"

# 2. Read the profile and list what to change in the copy.
python3 - "$profile" "$dest" "$work" <<'PY'
import json, pathlib, sys
profile, dest, work = json.load(open(sys.argv[1])), pathlib.Path(sys.argv[2]), pathlib.Path(sys.argv[3])
def files(globs):
    out = set()
    for g in globs:
        out.update(p for p in dest.glob(g) if p.is_file())
    return sorted(out)
def plain_texture(p):
    # Only a plain 2D texture is downscaled. A 3D texture or a texture array is a strip of
    # slices (the 33x33x33 colour LUT, 1089x33 px): resizing it breaks the slices (#43).
    imp = pathlib.Path(str(p) + ".import")
    return not imp.exists() or 'importer="texture"' in imp.read_text()
images = files(profile["texture_globs"])
kept = [p for p in images if not plain_texture(p)]
(work / "images").write_text("".join(f"{p}\n" for p in images if plain_texture(p)))
for p in kept:
    print(f"resize: kept {p.relative_to(dest)} as it is (not a plain 2D texture)")
music = sorted(p for d in profile["music_dirs"] for p in (dest / d).rglob("*.ogg"))
(work / "music").write_text("".join(f"{p}\n" for p in music))
(work / "drop").write_text("".join(f"{p}\n" for p in files(profile["drop_globs"])))
(work / "env").write_text(
    f"LIMIT={int(profile['texture_max_size'])}\n"
    f"RATE={int(profile['music_sample_rate'])}\n"
    f"QUALITY={profile['music_vorbis_quality']}\n"
    f"MAX_RATIO={float(profile['max_ratio'])}\n"
    f"MEASURE='{' '.join(profile['measure_dirs'])}'\n")
PY
# shellcheck disable=SC1091
. "$work/env"

# 3. Downscale the images with Godot, run outside any project so nothing is imported.
mkdir -p "$work/godot"
echo 'config_version=5' >"$work/godot/project.godot"
cat >"$work/godot/resize.gd" <<'GD'
extends SceneTree

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var limit := int(args[0])
	var resized := 0
	var failed := 0
	var list := FileAccess.get_file_as_string(args[1]).split("\n", false)
	for path in list:
		var img := Image.load_from_file(path)
		if img == null or img.is_empty():
			printerr("resize: cannot load ", path)
			failed += 1
			continue
		var w := img.get_width()
		var h := img.get_height()
		if maxi(w, h) <= limit:
			continue
		var s := float(limit) / float(maxi(w, h))
		img.resize(maxi(1, roundi(w * s)), maxi(1, roundi(h * s)), Image.INTERPOLATE_LANCZOS)
		var err := OK
		if path.get_extension().to_lower() == "png":
			err = img.save_png(path)
		else:
			err = img.save_jpg(path, 0.9)
		if err != OK:
			printerr("resize: cannot save ", path, " (", err, ")")
			failed += 1
			continue
		resized += 1
	print("resize: %d of %d images downscaled to at most %d px, %d failed" % [resized, list.size(), limit, failed])
	quit(1 if failed > 0 else 0)
GD
"$GODOT" --headless --path "$work/godot" --script res://resize.gd -- "$LIMIT" "$work/images" </dev/null >"$work/resize.log" 2>&1 || {
	echo "FAIL: downscaling the images, log:" >&2
	tail -20 "$work/resize.log" >&2
	exit 1
}
grep '^resize:' "$work/resize.log"

# 4. Re-code the music at a lower sample rate.
n=0
while IFS= read -r f; do
	"$FFMPEG" -nostdin -hide_banner -loglevel error -y -i "$f" -map_metadata 0 -vn \
		-c:a libvorbis -q:a "$QUALITY" -ar "$RATE" "$f.web.ogg"
	mv "$f.web.ogg" "$f"
	n=$((n + 1))
done <"$work/music"
echo "music: $n files re-coded at $RATE Hz, Vorbis quality $QUALITY"

# 5. Drop the files matching drop_globs.
n=0
while IFS= read -r f; do
	rm -f "$f"
	n=$((n + 1))
done <"$work/drop"
echo "drop: $n files removed"

# 6. Sizes, and the checkout untouched.
size() { # folder; bytes of the measured dirs
	local total=0 d b
	for d in $MEASURE; do
		[ -d "$1/$d" ] || continue
		b=$(du -sb "$1/$d" | cut -f1)
		total=$((total + b))
	done
	echo "$total"
}
src=$(size "$root")
web=$(size "$dest")
echo "asset size ($MEASURE): checkout $((src / 1048576)) MB, copy $((web / 1048576)) MB"
echo "copy: $dest"
status=0
if ! python3 -c "import sys; sys.exit(0 if $web <= $MAX_RATIO * $src else 1)"; then
	echo "FAIL: the copy is larger than $MAX_RATIO of the checkout"
	status=1
fi
if [ "$(git status --porcelain)" != "$before" ]; then
	echo "FAIL: the checkout changed:"
	git status --short | head -20
	status=1
fi
exit $status
