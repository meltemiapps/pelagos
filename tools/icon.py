# SPDX-License-Identifier: GPL-3.0-or-later
"""Cuts the icon artwork out of Design/icon-original.jpg.
The picture has a white page and its own rounded glass frame. Apple applies its own rounded mask, so the square is cut inside that frame."""
import pathlib; from PIL import Image
R = pathlib.Path(__file__).resolve().parents[1]
im = Image.open(R / "Design/icon-original.jpg").convert("RGB"); print(im.size)
S = im.width / 1024; c = [round(v * S) for v in (206, 194, 822, 810)]
im.crop(c).resize((1024, 1024), Image.LANCZOS).save(R / "Design/icon-source.png")
