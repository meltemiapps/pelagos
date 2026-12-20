# SPDX-License-Identifier: GPL-3.0-or-later
"""Downloads a small version of each chosen video and cuts a short, silent clip for the app. clips.txt holds: id start seconds."""
import subprocess; from common import *
API = "https://commons.wikimedia.org/w/api.php"; V = D / "video"; V.mkdir(exist_ok=True); APP = ROOT / "App/Media"; APP.mkdir(exist_ok=True)
CLIPS = {a: (float(b), float(c)) for a, b, c in (l.split() for l in (pathlib.Path(__file__).parent / "clips.txt").read_text().split("\n") if l.strip() and l[0] != "#")}
media = {k: r["video"] for k, r in load("media.json").items() if r.get("video")}; by = {v["file"]: k for k, v in media.items()}
for c in chunks(list(by), 20):
    r = get(API, {"action": "query", "titles": "|".join("File:" + f for f in c), "prop": "videoinfo", "viprop": "derivatives|url", "format": "json"})
    for p in r["query"]["pages"].values():
        k = by[p["title"][5:]]; out = V / f"{k}.webm"
        if out.exists(): continue
        # The re-encoded versions are served freely. Originals are limited.
        d = [x for x in p["videoinfo"][0]["derivatives"] if x.get("transcodekey", ".mpd")[-4:] != ".mpd" and x.get("height", 0) >= 300]; d.sort(key=lambda x: (abs(x["height"] - 720), "vp9" not in x["transcodekey"]))
        print(k, [x["transcodekey"] for x in d][:5], flush=True)
        if d: out.write_bytes(get(d[0]["src"], raw=True))
for k in media:
    s, o = V / f"{k}.webm", APP / f"v-{k}.mp4"
    if k not in CLIPS or not s.exists(): print("no clip:", k); o.unlink() if o.exists() else None; continue
    a, n = CLIPS[k]
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-ss", str(a), "-t", str(n), "-i", str(s), "-an", "-vf", "scale='min(960,iw)':-2,format=yuv420p", "-c:v", "libx264", "-profile:v", "high", "-preset", "slow", "-crf", "26", "-movflags", "+faststart", "-map_metadata", "-1", str(o)], check=True); print(k, o.stat().st_size // 1024, "KB")
