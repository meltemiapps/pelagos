# SPDX-License-Identifier: GPL-3.0-or-later
"""Shared helpers for the data builder. Everything it downloads stays in build/data."""
import json, pathlib, time, urllib.parse
ROOT = pathlib.Path(__file__).resolve().parents[2]; D = ROOT / "build/data"; D.mkdir(parents=True, exist_ok=True)
UA = "PelagosDataBuilder/0.1 (open source, GPLv3)"
LANGS = "el en be bg bs ca cs cy da de es et fi fr ga hr hu is it lt lv mk mt nb nl pl pt ro ru sk sl sq sr sv tr uk".split()
REGIONS = dict(aegean="22.5 34.5,29 34.5,29 41,22.5 41,22.5 34.5", mediterranean="-1 35,16 35,20 37,20 40,14 46,3 44,-1 40,-1 35", blacksea="27.5 41,42 41,42 47,27.5 47,27.5 41",
               iberian="-18 27,-6 33,-6 37.2,-8.5 38,-8.5 43,-1.5 43.2,-1.5 45,-18 45,-18 27", atlantic="-15 48,8.5 48,8.5 57.5,-15 60,-15 48", nordic="-25 60,4 58,31 69,31 72,-25 72,-25 60", baltic="9.5 53.5,30 53.5,30 66,17 66,9.5 58,9.5 53.5", rivers="2 46,27 46,27 53,2 51,2 46")
import http.client, ssl, threading
_keep = threading.local()
def _send(url, body, accept):
    """One open connection per host and thread. Opening many makes GBIF stall."""
    u = urllib.parse.urlsplit(url); pool = _keep.__dict__.setdefault("pool", {}); c = pool.get(u.netloc)
    if not c: c = http.client.HTTPSConnection(u.netloc, timeout=6); c.connect(); c.sock.settimeout(90); pool[u.netloc] = c
    try:
        h = {"User-Agent": UA, "Accept": accept}
        if body: h["Content-Type"] = "application/x-www-form-urlencoded"
        c.request("POST" if body else "GET", u.path + ("?" + u.query if u.query else ""), body, h); r = c.getresponse(); return r.status, r.headers, r.read()
    except Exception: pool.pop(u.netloc, None); c.close(); raise
def get(url, params=None, data=None, accept="application/json", tries=15, raw=False):
    if params: url += "?" + urllib.parse.urlencode(params, doseq=True)
    for n in range(tries):
        try: code, head, b = _send(url, urllib.parse.urlencode(data).encode() if data else None, accept)
        except Exception: time.sleep(min(n, 5)); continue
        if code in (301, 302, 303, 307, 308): url = urllib.parse.urljoin(url, head["Location"]); continue
        if code == 200:
            if raw: return b
            j = json.loads(b)
            if not (isinstance(j, dict) and "error" in j): return j
            print("waiting:", str(j["error"])[:100], flush=True); time.sleep(5 + 5 * n); continue
        if code in (400, 404, 410): raise RuntimeError(f"{code} {url[:200]}")
        w = head.get("Retry-After") or "0"; time.sleep(max(int(w) if w.isdigit() else 0, min(2 ** n, 30)))
    raise RuntimeError("gave up on " + url[:200])
def load(n): return json.loads((D / n).read_text())
def save(n, v): (D / n).write_text(json.dumps(v, ensure_ascii=False))
def chunks(l, n): return [l[i:i + n] for i in range(0, len(l), n)]
