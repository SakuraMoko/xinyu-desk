#!/usr/bin/env python3
"""Draw and export the original brand icon. Requires Pillow."""
import argparse
from pathlib import Path

from PIL import Image, ImageDraw


ROOT = Path(__file__).resolve().parents[1]
SIZE = 1024
ICO_SIZES = (16, 24, 32, 48, 64, 128, 256)


def toward(vertex, neighbor, ratio):
    return tuple(a + (b - a) * ratio for a, b in zip(vertex, neighbor))


def rounded_polygon(vertices, ratio):
    points = []
    for index, vertex in enumerate(vertices):
        start = toward(vertex, vertices[index - 1], ratio)
        end = toward(vertex, vertices[(index + 1) % len(vertices)], ratio)
        for step in range(17):
            t = step / 16
            points.append(tuple(
                (1 - t) ** 2 * a + 2 * (1 - t) * t * b + t ** 2 * c
                for a, b, c in zip(start, vertex, end)
            ))
    return points


def draw_icon():
    scale = 2
    canvas = SIZE * scale

    def scaled(points):
        return [(x * scale, y * scale) for x, y in points]

    outline = [(512, 36), (930, 265), (930, 759), (512, 988), (94, 759), (94, 265)]
    mask = Image.new("L", (canvas, canvas))
    ImageDraw.Draw(mask).polygon(scaled(rounded_polygon(outline, 0.12)), fill=255)
    icon = Image.new("RGBA", (canvas, canvas))
    draw = ImageDraw.Draw(icon)
    for y in range(canvas):
        t = y / (canvas - 1)
        color = tuple(round(a + (b - a) * t) for a, b in zip((35, 109, 221), (9, 29, 83)))
        draw.line((0, y, canvas, y), fill=(*color, 255))
    icon.putalpha(mask)
    draw = ImageDraw.Draw(icon)

    # A broken hexagonal frame surrounds three rising solid bars.
    frame = [(640, 286), (512, 216), (258, 355), (258, 669),
             (512, 808), (766, 669), (766, 578)]
    draw.line(scaled(frame), fill="white", width=58 * scale, joint="curve")
    radius = 29
    for x, y in (frame[0], frame[-1]):
        draw.ellipse(scaled([(x - radius, y - radius), (x + radius, y + radius)]), fill="white")
    for x, y in [(354, 580), (464, 620), (574, 660)]:
        draw.polygon(scaled([(x, y), (x + 73, y), (x + 216, y - 230), (x + 143, y - 230)]), fill="white")
    return icon.resize((SIZE, SIZE), Image.Resampling.LANCZOS)


def export(master, preview):
    if preview:
        master.save(preview)
    desktop = ROOT / "apps/desktop/resources"
    for path in (desktop / "linux").glob("crossdesk_*x*.png"):
        size = int(path.stem.split("_")[1].split("x")[0])
        master.resize((size, size), Image.Resampling.LANCZOS).save(path)
    master.save(desktop / "windows/crossdesk.ico", sizes=[(size, size) for size in ICO_SIZES])
    master.save(desktop / "macos/crossdesk.icns")

    android = ROOT / "apps/android/app/src/main/res/drawable-nodpi/mobile_brand.png"
    master.save(android)
    # Apple expects a full RGB canvas. Inset the mark for the system icon mask.
    ios = ROOT / "apps/ios/CrossDeskMobile/Assets.xcassets/AppIcon.appiconset/CrossDeskAppIcon-1024.png"
    background = Image.new("RGB", (SIZE, SIZE), "#091c48")
    inset = master.resize((870, 870), Image.Resampling.LANCZOS)
    background.paste(inset, (77, 77), inset)
    background.save(ios)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--input", type=Path, help="replace the original drawing with a 1024 × 1024 image")
    parser.add_argument("--preview", type=Path)
    args = parser.parse_args()
    master = Image.open(args.input).convert("RGBA") if args.input else draw_icon()
    if master.size != (SIZE, SIZE):
        parser.error("input must be 1024 × 1024")
    export(master, args.preview)
