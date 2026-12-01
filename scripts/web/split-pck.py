#!/usr/bin/env python3
"""Cut the web build's one pack into the packs of the plan, for scripts/build-web.sh.

    scripts/web/split-pck.py FULL_PCK PLAN_JSON OUT_DIR

FULL_PCK is the pack Godot exported from the cut copy (a PCK of format 2, Godot 4.4).
PLAN_JSON is what scripts/web/packs.gd wrote: the packs in download order and the res://
files of each. Every file of FULL_PCK goes to exactly one pack:
  - a file the plan names, and what Godot made of it in the export (its `.import` or `.remap`
    file and the files those point to, such as `.godot/imported/...`), to that file's pack;
  - Godot's own project files (`project.binary`, `.godot/*.cfg`, `.godot/*.bin`) to `boot`;
  - anything else to a last pack, `rest`.
Writes `index.pck` (the boot pack, which the page loads with the engine), `<name>.pck` for
each other pack, and `packs.json`: [{"name", "file", "bytes", "sha256", "needs"}] in download
order. Exits 1 when a file would be in two packs or a size limit is broken (LIMITS).
"""
import hashlib
import json
import os
import re
import struct
import sys

MB = 1024 * 1024
# The size limits. The design's are 10 MB boot, 40 MB before play and 200 MB in total
# (docs/designs/2026-11-30-web-build.md, "How the build makes it"). The owner raised them for
# now on #24 (2026-11-30 and 2026-12-01): boot 15 MB, before play 110 MB, and the total to fit
# 512 px textures plus the credits video (81 MB), which the game needs to start. #37 brings
# them back down.
LIMITS = [
    ("boot pack", ["boot"], 15 * MB),
    ("before play (boot, start, shared)", ["boot", "start", "shared"], 110 * MB),
    ("all packs", None, 250 * MB),
]
MAGIC = b"GDPC"
HEADER = struct.Struct("<4sIIIIIQ")  # magic, format, major, minor, patch, flags, file base
ALIGN = 32
PROJECT_FILES = re.compile(r"^res://(project\.binary|\.godot/[^/]+\.(cfg|bin))$")
REMAP_TARGET = re.compile(r'^(?:path|path\.[A-Za-z0-9_]+|dest_files)=(.*)$', re.M)


def read_pck(path):
    with open(path, "rb") as f:
        data = f.read()
    magic, fmt, major, minor, patch, flags, base = HEADER.unpack_from(data, 0)
    if magic != MAGIC or fmt != 2 or flags & 1:
        sys.exit(f"FAIL: {path} is not an unencrypted PCK of format 2 (format {fmt}, flags {flags})")
    pos = HEADER.size + 16 * 4
    (count,) = struct.unpack_from("<I", data, pos)
    pos += 4
    files = {}
    for _ in range(count):
        (n,) = struct.unpack_from("<I", data, pos)
        pos += 4
        name = data[pos:pos + n].rstrip(b"\0").decode("utf-8")
        pos += n
        ofs, size = struct.unpack_from("<QQ", data, pos)
        pos += 16
        md5 = data[pos:pos + 16]
        pos += 16
        (fflags,) = struct.unpack_from("<I", data, pos)
        pos += 4
        if fflags:
            sys.exit(f"FAIL: {name} in {path} has flags {fflags} (encrypted or a removal)")
        if not name.startswith("res://"):
            name = "res://" + name
        files[name] = (data[base + ofs:base + ofs + size], md5)
    return (major, minor, patch), files


def write_pck(path, version, entries):
    """entries: [(res path, bytes, md5)] in order."""
    names = []
    for name, _, _ in entries:
        # Godot 4.4 stores the path without `res://`, padded with zeros to a multiple of 4.
        raw = name.removeprefix("res://").encode("utf-8")
        names.append(raw + b"\0" * ((-len(raw)) % 4))
    dir_size = 4 + sum(4 + len(n) + 8 + 8 + 16 + 4 for n in names)
    base = HEADER.size + 16 * 4 + dir_size
    base += (-base) % ALIGN
    blobs, ofs = [], 0
    directory = struct.pack("<I", len(entries))
    for (name, blob, md5), raw in zip(entries, names):
        directory += struct.pack("<I", len(raw)) + raw + struct.pack("<QQ", ofs, len(blob)) + md5
        directory += struct.pack("<I", 0)
        pad = (-len(blob)) % ALIGN
        blobs.append(blob + b"\0" * pad)
        ofs += len(blob) + pad
    with open(path, "wb") as f:
        f.write(HEADER.pack(MAGIC, 2, *version, 0, base))
        f.write(b"\0" * 64)
        f.write(directory)
        f.write(b"\0" * (base - HEADER.size - 64 - len(directory)))
        for b in blobs:
            f.write(b)


def remap_targets(blob):
    """Files an `.import` or `.remap` file points to."""
    out = []
    for value in REMAP_TARGET.findall(blob.decode("utf-8", "replace")):
        out += re.findall(r'"(res://[^"]+)"', value)
    return out


def patch_html(out, manifest):
    """Make index.html fetch every pack before the game starts, and give the boot pack's new
    size to its progress bar. The WebPacks autoload (scripts/web/packs.gd) then mounts them.
    Until step 6 (#25) brings the menu-first loader."""
    path = os.path.join(out, "index.html")
    if not os.path.exists(path):
        return
    html = open(path, encoding="utf-8").read()
    sizes = {m["file"]: m["bytes"] for m in manifest}
    m = re.search(r"const GODOT_CONFIG = (\{.*\});", html)
    start = "\t\tengine.startGame({"
    end = "\t\t}).then(() => {\n\t\t\tsetStatusMode('hidden');"
    if not m or html.count(start) != 1 or html.count(end) != 1:
        sys.exit("FAIL: index.html is not the shape this script knows (Godot 4.4 default shell)")
    config = json.loads(m.group(1))
    config["fileSizes"].update(sizes)
    html = html.replace(m.group(0), "const GODOT_CONFIG = " + json.dumps(config, separators=(",", ":")) + ";")
    extra = [f for f in sizes if f != "index.pck"]
    html = html.replace(start, "\t\tPromise.all(%s.map((p) => engine.preloadFile(p, p))).then(() => engine.startGame({"
                        % json.dumps(extra))
    html = html.replace(end, "\t\t})).then(() => {\n\t\t\tsetStatusMode('hidden');")
    open(path, "w", encoding="utf-8").write(html)


def main():
    if len(sys.argv) != 4:
        print(__doc__.strip().splitlines()[2].strip(), file=sys.stderr)
        sys.exit(2)
    full, plan_path, out = sys.argv[1:]
    version, files = read_pck(full)
    plan = json.load(open(plan_path))
    order = list(plan["order"]) + ["rest"]

    # Which pack each source file is in, from the plan.
    pack_of_source = {}
    status = 0
    for name in plan["order"]:
        for src in plan["packs"][name]:
            if src in pack_of_source and pack_of_source[src] != name:
                print(f"FAIL: {src} is planned in {pack_of_source[src]} and {name}")
                status = 1
            pack_of_source[src] = name

    # Each file of the export, by the source file it was made from.
    source_of = {}
    for entry, (blob, _) in files.items():
        for suffix in (".import", ".remap"):
            if entry.endswith(suffix):
                src = entry[: -len(suffix)]
                source_of.setdefault(entry, src)
                for target in remap_targets(blob):
                    if target in files:
                        if source_of.get(target, src) != src:
                            print(f"FAIL: {target} is made from {source_of[target]} and {src}")
                            status = 1
                        source_of[target] = src
    pack_of = {}
    for entry in files:
        if PROJECT_FILES.match(entry):
            pack_of[entry] = "boot"
            continue
        src = source_of.get(entry, entry)
        pack_of[entry] = pack_of_source.get(src, "rest")

    # Write the packs, and the manifest in download order.
    os.makedirs(out, exist_ok=True)
    manifest, sizes, seen = [], {}, {}
    for name in order:
        entries = [(e, files[e][0], files[e][1]) for e in sorted(files) if pack_of[e] == name]
        if not entries:
            continue
        for e, _, _ in entries:
            if e in seen:
                print(f"FAIL: {e} is in {seen[e]} and {name}")
                status = 1
            seen[e] = name
        file = "index.pck" if name == "boot" else f"{name}.pck"
        write_pck(os.path.join(out, file), version, entries)
        data = open(os.path.join(out, file), "rb").read()
        needs = plan["needs"].get(name, ["boot"] if name != "boot" else [])
        manifest.append({"name": name, "file": file, "bytes": len(data),
                         "sha256": hashlib.sha256(data).hexdigest(), "needs": needs})
        sizes[name] = len(data)
        print(f"pack {name}: {file}, {len(entries)} files, {len(data) / MB:.1f} MB")
    if len(seen) != len(files):
        print(f"FAIL: {len(files) - len(seen)} files of the export are in no pack")
        status = 1
    with open(os.path.join(out, "packs.json"), "w") as f:
        json.dump(manifest, f, indent=2)
        f.write("\n")

    patch_html(out, manifest)

    for label, names, limit in LIMITS:
        total = sum(v for k, v in sizes.items() if names is None or k in names)
        mark = "ok  " if total <= limit else "FAIL"
        print(f"{mark} {label}: {total / MB:.1f} MB of at most {limit / MB:.0f} MB")
        if total > limit:
            status = 1
    sys.exit(status)


if __name__ == "__main__":
    main()
