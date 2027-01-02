#!/usr/bin/env python3
"""Cuts the original ChatGPT pictures in documentation/originals into the game's pictures.
Usage: python3 tools/build_art.py     Needs Pillow."""
import pathlib
from PIL import Image, ImageFilter
root = pathlib.Path(__file__).resolve().parent.parent; src = root / "documentation/originals"; out = root / "assets"

def save(im, rel, q=88):
    p = out / rel; p.parent.mkdir(parents=True, exist_ok=True)
    im.save(p, **({"quality": q, "method": 6} if p.suffix == ".webp" else {"optimize": True}))

def cells(name, cols, rows, size, pad=6, floor=10, low=False, haze=0):
    """Each picture of a sheet, trimmed and centred in a square. Shapes are found by what touches
    what, and belong to the cell their middle is in, so a part that crosses a grid line stays whole. `low` stands them on the bottom edge.
    `haze` is the strongest see-through mist around the shapes, which is taken away."""
    sheet = Image.open(src / name).convert("RGBA")
    if haze: sheet.putalpha(sheet.getchannel("A").point(lambda a: max(0, min(255, (a - haze) * 255 // (246 - haze)))))
    w, h = sheet.width / cols, sheet.height / rows; k = 4
    small = sheet.getchannel("A").resize((sheet.width//k, sheet.height//k), Image.BOX); sw, sh = small.size
    on = [a > floor for a in small.tobytes()]; masks = [Image.new("L", small.size) for _ in range(cols*rows)]
    for start in range(sw*sh):
        if not on[start]: continue
        on[start] = False; todo = [start]; shape = []
        while todo:
            i = todo.pop(); shape.append(i); x = i % sw
            for j, good in ((i-1, x > 0), (i+1, x < sw-1), (i-sw, i >= sw), (i+sw, i < sw*(sh-1))):
                if good and on[j]: on[j] = False; todo.append(j)
        cx = sum(i % sw for i in shape) / len(shape) * k; cy = sum(i // sw for i in shape) / len(shape) * k
        px = masks[min(int(cy/h), rows-1)*cols + min(int(cx/w), cols-1)].load()
        for i in shape: px[i % sw, i // sw] = 255
    for mask in masks:
        # Take the soft glow around a shape too, but never a part of another shape.
        others = [m for m in masks if m is not mask]
        mask = mask.filter(ImageFilter.MaxFilter(15 if floor > 10 else 3))
        for m in others: mask.paste(0, (0, 0), m.filter(ImageFilter.MaxFilter(3)))
        mask = mask.resize(sheet.size, Image.NEAREST)
        cell = Image.composite(sheet, Image.new("RGBA", sheet.size), mask)
        cell = cell.crop(cell.getchannel("A").point(lambda a: 255 if a > 24 else 0).getbbox()); f = (size - 2*pad) / max(cell.size)
        assert cell.width < w*1.35 and cell.height < h*1.35, "two pictures touch in " + name
        cell = cell.resize((max(1, round(cell.width*f)), max(1, round(cell.height*f))), Image.LANCZOS)
        if floor > 10:   # let glows fade out before the picture ends; solid parts are left alone
            px = cell.load(); fw, fh = cell.size
            for y in range(fh):
                for x in range(fw):
                    edge = min(x, y, fw-1-x, fh-1-y) / 42
                    if edge < 1 and px[x, y][3] < 200: px[x, y] = (*px[x, y][:3], round(px[x, y][3] * edge))
        sq = Image.new("RGBA", (size, size)); sq.alpha_composite(cell, ((size-cell.width)//2, size-pad-cell.height if low else (size-cell.height)//2))
        yield sq

def scene(name, rel):
    save(Image.open(src / name).convert("RGB").resize((1344, 896), Image.LANCZOS), rel, 84)

def brand(cx, cy, side, wide, splash):
    """Icon and splash from the cover. Positions are shares of its width and height."""
    cover = Image.open(src / "cover.webp").convert("RGB")
    def cut(s, n):
        s *= cover.height; x = min(max(cx*cover.width - s/2, 0), cover.width - s); y = min(max(cy*cover.height - s/2, 0), cover.height - s)
        return cover.crop((round(x), round(y), round(x+s), round(y+s))).resize((n, n), Image.LANCZOS)
    icon = cut(side, 512); save(icon, "brand/icon.png"); save(icon.resize((192, 192), Image.LANCZOS), "brand/icon_192.png")
    save(cut(wide, 432), "brand/icon_fg.png"); save(Image.new("RGB", (432, 432), icon.getpixel((8, 8))), "brand/icon_bg.png")
    save(Image.open(out / splash).convert("RGBA").resize((240, 240), Image.LANCZOS), "brand/splash.png")

names = ["knife", "handaxe", "spear", "khopesh", "bronze_shield", "bronze_helmet", "sword", "axe", "armour", "longsword", "urumi", "helmet", "ice_bow", "moon_staff", "ember", "star_sword", "sun_shield", "comet_hammer"]
for im, n in zip(cells("forge-pieces.webp", 6, 3, 320, 4, haze=196), names): save(im, f"pieces/{n}.webp", 90)
names = ["hammer", "bellows", "crucible", "tongs", "gloves", "coin", "anvil", "barrel", "trophy", "blueprint", "furnace", "ore"]
for im, n in zip(cells("forge-tools.webp", 4, 3, 256), names): save(im, f"tools/{n}.webp")
# The painted places stay in documentation/originals: the game shows a 3D scene instead.
brand(.5, .55, .9, 1, "tools/anvil.webp")
