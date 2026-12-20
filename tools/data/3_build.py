# SPDX-License-Identifier: GPL-3.0-or-later
"""Turns the guide, the open data and the media into the files that the app carries."""
import re, subprocess, sys; from common import *; from guide import guide
CORE = ROOT / "PelagosCore/Sources/PelagosCore/Resources"; APP = ROOT / "App/Media"; CORE.mkdir(exist_ok=True); APP.mkdir(exist_ok=True); H = pathlib.Path(__file__).parent
G, match, taxa, wd, media = guide(), load("match.json"), load("taxa.json"), load("wikidata.json"), load("media.json"); gb = load("gbif.json"); gb = {r: {int(m): v for m, v in x.items()} for r, x in gb.items()}
IUCN = {"Q211005": "LC", "Q719675": "NT", "Q278113": "VU", "Q96377276": "EN", "Q11394": "EN", "Q219127": "CR", "Q239509": "EW", "Q237350": "EX", "Q3245245": "DD"}
def status(o): return next((IUCN[q] for q in o.get("iucn", []) if q in IUCN), None)
FAM = {}                                                         # family names are Latin, so they need no translation
def names(sci, o):
    out = {}; latin = {sci.lower(), sci.split()[0].lower()}
    for l in LANGS:
        w = "no" if l == "nb" else l
        for n in (o.get("labels", {}).get(l), o.get("labels", {}).get("no") if l == "nb" else None, o.get("common", {}).get(l), o.get("links", {}).get(w)):
            n = re.sub(r"\s*\(.*\)$", "", n or "").strip()
            if n and n.lower() not in latin and not (len(n.split()) == 2 and n.split()[0].lower() == sci.split()[0].lower()) and len(n) < 60: out[l] = n[0].upper() + n[1:]; break
    # A scientific synonym in Latin letters is no name for a language with another alphabet.
    for l in ("el", "bg", "be", "mk", "ru", "uk", "sr"):
        if l in out and not re.search(r"[\u0370-\u03ff\u0400-\u04ff]", out[l]): del out[l]
    return out
HAND = {}                                                        # names.txt, chosen by hand
for x in (H / "names.txt").read_text().split("\n"):
    if " | " in x and x[0] != "#":
        k, *n = [a.strip() for a in x.split("|")]; assert len(n) == 4, x; HAND.setdefault(k, {}).update(zip(("it", "es", "pt", "fr"), n))
    elif x and x[0] != "#": l, k, n = x.split(" ", 2); HAND.setdefault(k, {})[l] = n
assert not set(HAND) - {g["id"] for g in G}
def season(key, reg):
    t = gb[reg]; n = [t[m][1].get(str(key), 0) for m in range(1, 13)]
    if sum(n) < 60: return None
    s = [a / max(t[m][0], 1) if t[m][0] >= 50 else 0 for m, a in enumerate(n, 1)]; s = [(s[i - 1] + 2 * s[i] + s[(i + 1) % 12]) / 4 for i in range(12)]; top = max(s)
    return "".join(str(3 if x >= .7 * top else 2 if x >= .4 * top else 1 if x >= .1 * top else 0) for x in s)
def run(*a): subprocess.run(a, check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
SRC = D / "media"; fish = []; problems = []
credit = lambda x: x and dict(author=x["author"], license=x["license"], page=x["page"])
for g in G:
    k, o, m = g["id"], wd.get(g["sci"], {}), match[g["id"]]; md = media.get(k, {}); p, v = md.get("photo"), md.get("video")
    if p:
        for dst, px, q in ((CORE / f"t-{k}.heic", 420, 55), (APP / f"p-{k}.heic", 1280, 55)):
            if not dst.exists() or dst.stat().st_mtime < (SRC / f"{k}.src").stat().st_mtime: run("sips", "-s", "format", "heic", "-s", "formatOptions", str(q), "-Z", str(px), str(SRC / f"{k}.src"), "--out", str(dst))
    vid = (APP / f"v-{k}.mp4").exists()
    n = names(g["sci"], o); n.update(HAND.get(k, {})); n.update({l: g["text"][l]["name"] for l in ("en", "el")})
    seen = {r: s for r in g["regions"] if (s := season(m["speciesKey"], r))}
    for r in g["regions"]:
        if gb[r][0][1].get(str(m["speciesKey"]), 0) == 0: problems.append(f"{k}: listed in {r} without any record")
    fish.append(dict(id=k, scientific=g["sci"], order=m.get("order", ""), family=m.get("family", ""), group=g["group"], habitat=g["habitat"], regions=g["regions"], depth=g["depth"], size=g["size"], hazards=g["hazards"], status=status(o), eats=g["eats"], like=g["like"], names=n,
        text={l: {a: g["text"][l][a] for a in ("look", "story", "tip")} for l in ("en", "el")}, seen=seen, photo=credit(p), video=credit(v) if vid else None))
def dump(path, x): path.write_text(json.dumps(x, ensure_ascii=False, separators=(",", ":"), sort_keys=True) + "\n")
dump(CORE / "fish.json", fish); ids = {f["id"] for f in fish}; places = []
for b in re.findall(r"(\w+) \| (\w+) \| (\w\w) \| (\w+) \| ([\d.-]+) \| ([\d.-]+) \| ([^\n]+)\n([^\n]+) / ([^\n]+)\n([^\n]+) / ([^\n]+)", (H / "places.txt").read_text()):
    f = b[6].split(); assert not set(f) - ids, (b[0], set(f) - ids)
    for x in f:
        if b[1] not in next(g for g in G if g["id"] == x)["regions"]: problems.append(f"{b[0]}: {x} is not listed for {b[1]}")
    places.append(dict(id=b[0], region=b[1], country=b[2], habitat=b[3], latitude=float(b[4]), longitude=float(b[5]), fish=f, names={"en": b[7], "el": b[9]}, tips={"en": b[8], "el": b[10]}))
dump(CORE / "places.json", places); arts = []; ls = (H / "articles.txt").read_text().strip().split("\n"); assert len(ls) % 9 == 0, len(ls)
for i in range(0, len(ls), 9): a, s = ls[i].split(" | "); arts.append(dict(id=a, symbol=s, body={"en": dict(title=ls[i + 1], paragraphs=ls[i + 2:i + 5]), "el": dict(title=ls[i + 5], paragraphs=ls[i + 6:i + 9])}))
dump(CORE / "articles.json", arts); own = {match[g["id"]]["speciesKey"] for g in G}; cat = []
for key, t in taxa.items():
    if int(key) in own or t["rank"] != "SPECIES" or t["taxonomicStatus"] != "ACCEPTED" or not re.fullmatch(r"[A-Z][a-z]+ [a-z-]+", t["canonicalName"] or ""): continue
    o = wd.get(t["canonicalName"], {}); n = names(t["canonicalName"], o)
    cat.append(dict(scientific=t["canonicalName"], order=t["order"] or "", family=t["family"] or "", status=status(o), names=n, regions=[r for r in REGIONS if gb[r][0][1].get(key, 0) >= 5]))
cat.sort(key=lambda x: x["scientific"]); dump(APP / "catalogue.json", cat)
print(len(fish), "fish,", sum(bool(f["photo"]) for f in fish), "photos,", sum(bool(f["video"]) for f in fish), "videos,", len(places), "places,", len(arts), "guides,", len(cat), "in the catalogue;", sum("el" in c["names"] for c in cat), "with Greek names")
print("seasons:", sum(len(f["seen"]) for f in fish), "| names per language:", {l: sum(l in f["names"] for f in fish) for l in LANGS}); print("\n".join(problems))
