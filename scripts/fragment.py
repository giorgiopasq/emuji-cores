#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
# fragment.py <cores.json> <id> <outdir>: index entry for a freshly built core.
# URLs point at the GitHub release the workflow creates for it.
import hashlib, json, os, sys

manifest, core_id, out = sys.argv[1], sys.argv[2], sys.argv[3]
core = json.load(open(manifest))["cores"][core_id]
repo = os.environ.get("GITHUB_REPOSITORY", "giorgiopasq/emuji-cores")
# Every build gets its own, never-modified release: builds are not
# bit-for-bit reproducible, so re-uploading files under an existing tag
# would break the checksums an older index.json points to.
build = os.environ.get("GITHUB_RUN_NUMBER", "local")
windows = os.environ.get("EMUJI_PLATFORM") == "windows"
tag = f"{core_id}-{core['version']}-{'win-' if windows else ''}b{build}"
base = f"https://github.com/{repo}/releases/download/{tag}/"

def entry(name):
    path = os.path.join(out, name)
    h = hashlib.sha256()
    with open(path, "rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return {"url": base + name, "sha256": h.hexdigest(), "size": os.path.getsize(path)}

library = core["library"][:-3] + ".dll" if windows else core["library"]
item = {
    "name": core["name"],
    "version": core["version"],
    "systems": core["systems"],
    "license": core["license"],
    "library": library,
    "tag": tag,
    "core": entry(library + ".zip"),
    "source": entry(f"{core_id}-{core['version']}-src.tar.xz"),
    "upstream": {"url": core["source"], "commit": core["commit"]},
}
if "assets" in core:
    item["assets"] = dict(entry(core["assets"]["file"]), check=core["assets"]["check"])
if windows:
    # Under the core's entry, beside the Linux build (see update-index.py).
    keep = ("version", "library", "tag", "core", "source", "upstream", "assets")
    item = {"platforms": {"windows-x64": {k: v for k, v in item.items() if k in keep}}}
print(json.dumps({core_id: item}, indent=2))
