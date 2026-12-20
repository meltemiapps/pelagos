# SPDX-License-Identifier: GPL-3.0-or-later
"""Reads the hand-written guide in fish_*.txt."""
import pathlib, sys
H = pathlib.Path(__file__).parent
def guide():
    out = []
    for f in sorted(H.glob("fish_*.txt")):
        for block in f.read_text().split("@ ")[1:]:
            ls = block.strip().split("\n"); assert len(ls) == 7, (len(ls), ls[0])
            slug, sci, group, habitat, regions, depth, size, flags, eats, like = [x.strip() for x in ls[0].split("|")]
            a, b = map(int, depth.split("-")); t = {}
            for l, i in (("en", 1), ("el", 4)):
                assert ls[i].startswith(l + " "), ls[i]; name, look = ls[i][3:].split(" / ", 1); t[l] = dict(name=name, look=look, story=ls[i + 1], tip=ls[i + 2])
            out.append(dict(id=slug, sci=sci, group=group, habitat=habitat, regions=regions.split(), depth=[a, b], size=int(size), hazards=[x for x in flags.split() if x != "-"], eats=eats[5:].split(), like=like[5:].split(), text=t))
    ids = {o["id"] for o in out}; assert len(ids) == len(out)
    for o in out:
        for x in o["eats"] + o["like"]: assert x in ids and x != o["id"], (o["id"], x)
    return out
if __name__ == "__main__": g = guide(); print(len(g), "fish")
