import base64
import hashlib
import json
import re
import sys
from pathlib import Path

from fontTools.ttLib import TTFont


def kebab(s):
    s = re.sub(r"(?<=[a-z])(?=[A-Z])", " ", s)
    return re.sub(r"[^a-z0-9]+", "-", s.lower()).strip("-")


def sri(path):
    return "sha256-" + base64.b64encode(hashlib.sha256(path.read_bytes()).digest()).decode()


lock = {}
args = sys.argv[1:]
for name, font_dir in zip(args[0::2], args[1::2]):
    families = {}
    for f in sorted(Path(font_dir).iterdir()):
        if f.suffix not in (".otf", ".ttf"):
            continue
        font = TTFont(f, lazy=True)
        names = font["name"]
        family = names.getDebugName(16) or names.getDebugName(1)
        style = names.getDebugName(17) or names.getDebugName(2)
        variable = "fvar" in font
        fam_slug = kebab(family) + ("-variable" if variable else "")
        entry = families.setdefault(fam_slug, {"family": family, "fonts": {}})
        if variable:
            entry["variable"] = True
        font_slug = f"{fam_slug}-{kebab(style)}"
        if font_slug in entry["fonts"]:
            sys.exit(f"duplicate font slug {font_slug} ({f.name})")
        entry["fonts"][font_slug] = {"file": f.name, "hash": sri(f)}
    lock[name] = families

json.dump(lock, sys.stdout, indent=2, sort_keys=True)
print()
