# SPDX-License-Identifier: GPL-3.0-or-later
"""Photos and videos from Wikimedia Commons. Only public domain, CC0, CC BY and CC BY-SA files are taken. build/data/pick.json can name a better file: {"seabass": {"photo": "File name.jpg"}}."""
import html, re, subprocess; from common import *; from guide import guide
API = "https://commons.wikimedia.org/w/api.php"; OK = re.compile(r"^(CC0|CC BY(-SA)? \d|Public domain|CC-BY(-SA)?|CC BY(-SA)?)", re.I)
M = D / "media"; M.mkdir(exist_ok=True); wd = load("wikidata.json"); PICK = json.loads((pathlib.Path(__file__).parent / "pick.json").read_text())
clean = lambda s: re.sub(r"\s+", " ", html.unescape(re.sub(r"<[^>]+>", " ", s or ""))).strip()
P = {"action": "query", "prop": "imageinfo", "iiprop": "url|extmetadata|size|mime", "iiurlwidth": 1280, "iiextmetadatafilter": "LicenseShortName|Artist|Credit", "format": "json"}
def rows(r):
    out = {}
    for p in r.get("query", {}).get("pages", {}).values():
        if "imageinfo" in p:
            i = p["imageinfo"][0]; e = i.get("extmetadata", {}); g = lambda k: clean(e.get(k, {}).get("value"))
            out[p["title"][5:]] = dict(url=i.get("thumburl") or i["url"], full=i["url"], w=i["width"], h=i["height"], mime=i["mime"], license=g("LicenseShortName"), author=(g("Artist") or g("Credit") or "Wikimedia Commons")[:90], page=i["descriptionurl"], duration=i.get("duration"))
    return out
def info(titles):
    out = {}
    for c in chunks(titles, 20): out.update(rows(get(API, dict(P, titles="|".join("File:" + t for t in c)))))
    return out
# Commons allows few requests a minute, so one request covers a whole category.
def category(sci): return rows(get(API, dict(P, generator="categorymembers", gcmtitle="Category:" + sci, gcmtype="file", gcmlimit=50)))
VID = (".webm", ".ogv", ".mpg", ".mp4")
res = json.loads((D / "media.json").read_text()) if (D / "media.json").exists() else {}
G = guide(); own = lambda s: [f.replace("_", " ") for k in ("img", "vid") for f in wd.get(s["sci"], {}).get(k, [])]
known = info(sorted({f for s in G for f in own(s)} | {v for x in PICK.values() for v in x.values() if v != "-"}))
def good(n, x, kind): return OK.match(x["license"]) and (x["w"] > 1280 and x["w"] >= x["h"] and x["mime"] in ("image/jpeg", "image/png") if kind == "photo" else x["mime"].startswith("video") and min(x["w"], x["h"]) >= 360)
for s in G:
    k, r, pick = s["id"], res.setdefault(s["id"], {}), PICK.get(s["id"], {})
    need = [m for m in ("photo", "video") if m not in r or pick.get(m) and (r[m] or {}).get("file", "-") != pick[m]]
    if not need: continue
    files = {n: known[n] for n in own(s) if n in known}
    if any(m not in pick for m in need): files.update(category(s["sci"]))
    r["seen"] = {m: [n for n, x in files.items() if good(n, x, m)] for m in ("photo", "video")}
    for m in need:
        c = [pick[m]] if m in pick else r["seen"][m]; c = [n for n in c if n in files or n in known]
        r[m] = dict({**known, **files}[c[0]], file=c[0]) if c else None
    if "photo" in need and r["photo"]: (M / f"{k}.src").write_bytes(get(r["photo"]["url"], raw=True))
    print(k, "|", (r["photo"] or {}).get("file"), "|", (r["photo"] or {}).get("license"), "|", (r["video"] or {}).get("file"), (r["video"] or {}).get("duration"), len(r["seen"]["photo"]), flush=True); save("media.json", res)
