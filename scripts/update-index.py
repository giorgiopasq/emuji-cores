#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
# update-index.py <index.json> <fragment.json>...
# Merges freshly built cores into index.json, the file Emuji reads.
import json, sys, datetime

path = sys.argv[1]
try:
    index = json.load(open(path))
except FileNotFoundError:
    index = {"schema": 1, "cores": {}}
for frag in sys.argv[2:]:
    index["cores"].update(json.load(open(frag)))
index["cores"] = dict(sorted(index["cores"].items()))
index["updated"] = datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
with open(path, "w") as f:
    json.dump(index, f, indent=2)
    f.write("\n")
