"""Match the J-35A and J-16 factory paint to the F-18 without tinting other skins."""
from pathlib import Path

import numpy as np
from PIL import Image

art = Path(__file__).resolve().parents[1] / "Game" / "art"


def image(jet, slot):
    return Image.open(art / f"jet{jet}_Paint{jet}_{slot}.png").convert("RGB")


def base_color(im):
    return np.median(np.asarray(im.resize((256, 256))), axis=(0, 1))


for slot in range(3):
    target = base_color(image(5, slot))
    for jet in (1, 2):
        original = image(jet, slot)
        base = base_color(original)
        # Map the base tone exactly, anchoring dark panel lines and white markings.
        colors = []
        for src, dst in zip(base, target):
            colors.extend(np.interp(np.arange(256), [0, src, 255], [0, dst, 255]).round().astype(int).tolist())
        original.point(colors).save(art / f"factory_{jet}_{slot}.png", optimize=True)
