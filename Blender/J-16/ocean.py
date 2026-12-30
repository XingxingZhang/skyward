"""Bake the J-16 Ocean Blue livery over the factory panel lines and markings."""
from pathlib import Path

import numpy as np
from PIL import Image, ImageColor, ImageDraw, ImageFilter

ART = Path(__file__).resolve().parents[2] / "Game" / "art"


def camouflage(x, y, palette):
    # Project the B1 plan view onto both wing and fuselage UVs.
    u = x + 16*np.sin(y*.047+x*.012) + 6*np.sin(x*.072-y*.054)
    v = y + 15*np.sin(x*.049+y*.009) + 5*np.sin(y*.088+x*.073)
    wave = np.sin((u-.48*v)*.033) + .86*np.cos((v+.63*u)*.032) + .34*np.sin(u*.073+v*.019)
    colors = np.array([ImageColor.getrgb("#"+c) for c in palette], dtype=np.uint8)
    return Image.fromarray(colors[np.select([wave < -.26, wave > .99], [0, 2], default=1)])


def bake(slot):
    original = Image.open(ART / f"jet2_Paint2_{slot}.png").convert("RGB")
    w, h = original.size
    v, u = np.indices((h, w), dtype=np.float32)
    if slot == 2:
        # Each half of the fin texture is a different face with its own lettering.
        z = 4.3 - (v % (h//2)) * 9/h
        finish = camouflage(480-(3+6*u/w)*35, 220-z*35, ("1c334a", "31516c", "557793"))
        draw = ImageDraw.Draw(finish)
        for offset in (0, h//2):
            draw.rectangle((0, offset, w, offset+int(.91*h/9)), "#243d57")
            draw.line((0, offset+int(.94*h/9), w, offset+int(.94*h/9)), "#7997ae", 4)
    else:
        x = 480 + (12-v/128)*(960/27.5)
        y = 300 + (u/128-8)*(960/27.5)
        palette = ("253f5b", "426889", "7196ad") if slot == 0 else ("486681", "617f99", "829eb1")
        finish = camouflage(x, y, palette)
        draw = ImageDraw.Draw(finish)
        for side in (-1, 1):
            def polygon(points, ink):
                draw.polygon([(round(w/2+side*a*128), round((12-b)*128)) for a,b in points], ink)
            polygon([(7.42,-3.6), (8,-3.6), (8,-6.5), (7.42,-6.5)], "#243c56")
            polygon([(2.13,-5.56), (5.25,-8.18), (5.25,-8.55), (2.13,-5.84)], "#273f56")
            polygon([(.39,-7.8), (1.12,-7.8), (1.12,-11.5), (.39,-11.5)], "#243d57")
            if slot == 0:
                polygon([(0,8.83), (.48,8.35), (.72,6.93), (.71,4.65),
                         (.55,3.60), (0,2.35)], "#233d54")
    # Preserve factory stencils, insignia, rivets and dirt without tinting the glass or exhausts.
    detail = np.asarray(original, dtype=np.float32)[:,:,1] - [110,138,102][slot]
    pixels = np.asarray(finish.filter(ImageFilter.GaussianBlur(4)), dtype=np.float32)
    pixels += detail[:,:,None] * .92
    result = Image.fromarray(pixels.clip(0,255).astype(np.uint8))
    result.quantize(224, dither=Image.Dither.NONE).convert("RGB").save(ART / f"j16_ocean_{slot}.png")


if __name__ == "__main__":
    for index in range(3):
        bake(index)
