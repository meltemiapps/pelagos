#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""Builds the String Catalogs from tools/strings/. Each <language>.txt has the rows of en.txt in the same order, split by "|".
shared.json holds texts that came from Alcyone, another GPLv3 app by Meltemi Apps. Prints every gap it finds."""
import json, pathlib, re, sys
sys.path.insert(0, str(pathlib.Path(__file__).parent)); from keys import keys
R = pathlib.Path(__file__).parent.parent; S = R / "tools/strings"
NEVER = {"Pelagos", "meltemiapps.co.uk"}                        # the same in every language
PHRASE = "Fish of the day in ${applicationName}"
def rows(l): return [x for r in (S / f"{l}.txt").read_text().rstrip("\n").split("\n") for x in r.split("|")]
def build():
    en = rows("en"); langs = sorted(f.stem for f in S.glob("*.txt")); out = {k: {} for k in en}; bad = []
    if len(set(en)) != len(en): bad.append("a text appears twice in en.txt")
    for l in langs:
        r = rows(l)
        if len(r) != len(en): bad.append(f"{l}: {len(r)} texts instead of {len(en)}"); continue
        for k, v in zip(en, r): out[k][l] = v.strip()
    out |= json.loads((S / "shared.json").read_text())
    for k, t in out.items():
        for l in langs:
            v = t.get(l, "")
            if not v: bad.append(f"{l}: no text for {k!r}")
            elif sorted(re.findall(r"%\S+", v)) != sorted(re.findall(r"%\S+", k)) and "%" in k + v: bad.append(f"{l}: placeholders differ in {v!r}")
            elif ("Pelagos" in k) != ("Pelagos" in v) and "Pelagos" in k: bad.append(f"{l}: the app's name is missing in {v!r}")
    for k in sorted(keys() - set(out) - NEVER - {PHRASE}):
        if re.sub(r"%\S+|[\W\d_]", "", k): bad.append(f"the code uses {k!r}, which has no translations")
    for k in sorted(set(out) - keys()) if keys() else []: bad.append(f"{k!r} is never used")
    return out, langs, bad
def catalogue(x): return json.dumps({"sourceLanguage": "en", "strings": {k: {"extractionState": "manual", "localizations": {l: {"stringUnit": {"state": "translated", "value": v}} for l, v in sorted(t.items())}} for k, t in sorted(x.items())}, "version": "1.0"}, ensure_ascii=False, indent=1) + "\n"
if __name__ == "__main__":
    out, langs, bad = build()
    if "--check" not in sys.argv:
        (R / "Shared/Resources/Localizable.xcstrings").write_text(catalogue(out))
        (R / "App/AppShortcuts.xcstrings").write_text(catalogue({PHRASE: {l: PHRASE if l == "en" else v + " ${applicationName}" for l, v in out["Fish of the day"].items()}}))
    print("\n".join(bad)); print(f"{len(langs)} languages, {len(out)} texts, {len(bad)} problems")
