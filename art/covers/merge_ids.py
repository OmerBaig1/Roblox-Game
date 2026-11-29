"""Merge an upload_image result (JSON on stdin, url -> rbxassetid) into uploaded.json (or the file named as argument) (slug -> rbxassetid)."""
import json, os, sys
f = os.path.join(os.path.dirname(__file__), sys.argv[1] if len(sys.argv) > 1 else "uploaded.json")
d = json.load(open(f)) if os.path.exists(f) else {}
for url, aid in json.load(sys.stdin).items():
    d[url.rsplit("/", 1)[1][:-4]] = aid
json.dump(d, open(f, "w"), indent=1, sort_keys=True)
print(len(d))
