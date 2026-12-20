# SPDX-License-Identifier: GPL-3.0-or-later
"""GBIF record counts per sea region and month (CC0 and CC BY records only) and names, status and media links from Wikidata (CC0)."""
from concurrent.futures import ThreadPoolExecutor
from common import *; from guide import guide
G = "https://api.gbif.org/v1/"; g = guide(); match = {}
for s in g:
    m = get(G + "species/match", {"name": s["sci"], "phylum": "Chordata", "kingdom": "Animalia"}); match[s["id"]] = m; k = m.get("speciesKey")
    if m["matchType"] != "EXACT" or not k: print("CHECK", s["sci"], m)
# Fish are four classes plus every order of the phylum that has no class.
tops = [121, 120, 119, 11881065]; off = 0
while True:
    r = get(G + "species/44/children", {"limit": 100, "offset": off}); off += 100
    tops += [x["key"] for x in r["results"] if x.get("rank") == "ORDER" and x.get("taxonomicStatus") == "ACCEPTED" and x["canonicalName"] != "Copelata"]
    if r["endOfRecords"] or off >= 400: break  # classes and orders come first
print(len(tops), "fish taxa")
def f(a):
    reg, m = a; n, c = 0, {}
    p = {"taxonKey": tops, "geometry": f"POLYGON(({REGIONS[reg]}))", "limit": 0, "facet": "speciesKey", "facetLimit": 1500, "license": ["CC0_1_0", "CC_BY_4_0"], "year": "1990,2026", "occurrenceStatus": "PRESENT"}
    if m: p["month"] = m
    r = get(G + "occurrence/search", p); return reg, m, r["count"], {x["name"]: x["count"] for x in (r["facets"][0]["counts"] if r["facets"] else [])}
out = {}
with ThreadPoolExecutor(3) as ex:
    for reg, m, n, c in ex.map(f, [(r, m) for r in REGIONS for m in range(13)]):
        out.setdefault(reg, {})[m] = [n, c]
        if not m: print(reg, n, len(c), "species", flush=True)
save("gbif.json", out); save("match.json", match)
keys = sorted({k for r in out.values() for k, n in r["0"if "0" in r else 0][1].items() if n >= 5}); print(len(keys), "species in the catalogue")
def sp(k): x = get(G + "species/" + k); return k, {a: x.get(a) for a in ("canonicalName", "order", "family", "class", "rank", "taxonomicStatus")}
with ThreadPoolExecutor(6) as ex: cat = dict(ex.map(sp, keys))
save("taxa.json", cat)
names = sorted({v["canonicalName"] for v in cat.values()} | {s["sci"] for s in g}); pairs = []
for c in chunks(names, 300):
    q = "SELECT ?s ?n WHERE { VALUES ?n { %s } ?s wdt:P225 ?n }" % " ".join(json.dumps(n) for n in c)
    pairs += [(b["s"]["value"].rsplit("/", 1)[1], b["n"]["value"]) for b in get("https://query.wikidata.org/sparql", data={"query": q, "format": "json"}, accept="application/sparql-results+json")["results"]["bindings"]]; time.sleep(1)
nm = dict(pairs); wd = {}
def val(e, p): return [x["mainsnak"]["datavalue"]["value"] for x in sorted(e.get("claims", {}).get(p, []), key=lambda x: x["rank"] != "preferred") if x["mainsnak"].get("datavalue") and x["rank"] != "deprecated"]
def ent(c): return get("https://www.wikidata.org/w/api.php", {"action": "wbgetentities", "ids": "|".join(c), "props": "labels|claims|sitelinks", "languages": "|".join(LANGS + ["no"]), "format": "json", "maxlag": 5})["entities"]
with ThreadPoolExecutor(3) as ex:
    for es in ex.map(ent, chunks([p[0] for p in pairs], 50)):
        for k, e in es.items():
            o = {"q": k, "labels": {a: b["value"] for a, b in e.get("labels", {}).items()}, "links": {a[:-4]: b["title"] for a, b in e.get("sitelinks", {}).items() if a.endswith("wiki")}, "img": val(e, "P18"), "vid": val(e, "P10"), "iucn": [v["id"] for v in val(e, "P141")], "common": {}}
            for v in val(e, "P1843"): o["common"].setdefault("nb" if v["language"] in ("no", "nn") else v["language"], v["text"])
            n = nm[k]
            if n not in wd or len(o["links"]) > len(wd[n]["links"]): wd[n] = o
save("wikidata.json", wd); print(len(wd), "Wikidata items,", sum(bool(o["vid"]) for o in wd.values()), "with video")
for s in g:
    o = wd.get(s["sci"]); 
    if not o: print("no item", s["sci"]); continue
    print(s["id"], "|", s["text"]["el"]["name"], "| wikidata el:", o["labels"].get("el"), o["common"].get("el"), "| langs", len({**o["labels"], **o["common"]}), "| vid", len(o["vid"]))
