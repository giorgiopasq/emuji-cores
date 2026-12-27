#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
# update-index.py <index.json> <fragment.json>...
# Merges freshly built cores into index.json, the file Emuji reads.
#
# "previous" lists the builds an entry has replaced, the newest first, one for
# each source commit: a quick save can be read only by the version that made
# it, so Emuji (0.38.2 on) downloads that one when it isn't on the computer.
# The releases they point to must stay.
import json, sys, datetime

KEEP = ("version", "library", "upstream", "core")


def commit(entry):
    return entry.get("upstream", {}).get("commit", "")


def with_previous(new, old):
    """`new`, and after it everything `old` was or had been."""
    earlier = [{k: old[k] for k in KEEP if k in old}] if old.get("core") else []
    seen, out = {commit(new)}, []
    for build in earlier + old.get("previous", []):
        if commit(build) and commit(build) not in seen:
            seen.add(commit(build))
            out.append(build)
    new.pop("previous", None)
    if out:
        new["previous"] = out
    return new


def merge(index, fragment):
    for core_id, item in fragment.items():
        old = index["cores"].get(core_id, {})
        if set(item) == {"platforms"}:
            # Another platform's build: added beside the Linux one.
            if not old:
                continue  # no Linux entry yet: wait for it
            platforms = old.setdefault("platforms", {})
            for name, build in item["platforms"].items():
                platforms[name] = with_previous(build, platforms.get(name, {}))
            index["cores"][core_id] = old
        else:
            # The Linux build: the other platforms' builds stay.
            if "platforms" in old:
                item["platforms"] = old["platforms"]
            index["cores"][core_id] = with_previous(item, old)


def main():
    path = sys.argv[1]
    try:
        index = json.load(open(path))
    except FileNotFoundError:
        index = {"schema": 1, "cores": {}}
    for frag in sys.argv[2:]:
        merge(index, json.load(open(frag)))
    index["cores"] = dict(sorted(index["cores"].items()))
    index["updated"] = datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
    with open(path, "w") as f:
        json.dump(index, f, indent=2)
        f.write("\n")


if __name__ == "__main__":
    main()
