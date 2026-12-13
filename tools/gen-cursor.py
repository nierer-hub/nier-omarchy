#!/usr/bin/env python3
"""Build the NieR-Pod cursor theme from the drawings in cursor/.

Writes an XCursor theme: the pod (main pointer, the hand over clickable
things, and over text), the resize and move arrows, the busy spinner, and a
claw for grabbing. Every other shape (forbidden, drag and drop) is inherited
from Adwaita.

    tools/gen-cursor.py [output-dir]     default: cursor/NieR-Pod

Needs rsvg-convert and ImageMagick.
"""
import math
import os
import re
import struct
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SOURCE = os.path.join(ROOT, "cursor")
NOMINAL = [24, 32, 48, 64, 96]
FILL = "#dad4bb"
EDGE = "#1e1d1a"


def read(name):
    with open(os.path.join(SOURCE, name)) as f:
        return f.read()


# A slimmer arrow for the four-way move shape, whose heads would otherwise
# run into each other.
SLIM = "M3 16 L8 11.5 V14.5 H24 V11.5 L29 16 L24 20.5 V17.5 H8 V20.5 Z"


def arrows(angles, d=None):
    """The resize arrow at each angle; all edges go under all fills, so
    crossed arrows join into one shape."""
    d = d or re.search(r'<path d="([^"]+)"', read("resize.svg"))[1]
    edges = "".join(f'<path transform="rotate({a} 16 16)" d="{d}" fill="none" stroke="{EDGE}" '
                    f'stroke-width="3" stroke-linejoin="round"/>' for a in angles)
    fills = "".join(f'<path transform="rotate({a} 16 16)" d="{d}" fill="{FILL}"/>' for a in angles)
    return ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 32 32" width="32" height="32">'
            + edges + fills + "</svg>")


FRAMES = 8            # steps in one turn of the spinner
DELAY = 90            # milliseconds a step
TRAIL = [FILL, "#b4af9a", "#7f7a69"]   # the lit square and the two behind it
REST = "#4e4b42"


def ring(frame, cx, cy, radius, side):
    """Eight squares in a ring, lit one after another."""
    out = ""
    for k in range(FRAMES):
        angle = math.radians(k * 360 / FRAMES - 90)
        x = cx + radius * math.cos(angle) - side / 2
        y = cy + radius * math.sin(angle) - side / 2
        behind = (frame - k) % FRAMES
        colour = TRAIL[behind] if behind < len(TRAIL) else REST
        out += (f'<rect x="{x:.2f}" y="{y:.2f}" width="{side}" height="{side}" fill="{colour}" '
                f'stroke="{EDGE}" stroke-width="{side * 0.3:.2f}" paint-order="stroke"/>')
    return out


def spinner(frame):
    return ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 32 32" width="32" height="32">'
            + ring(frame, 16, 16, 9.5, 4.5) + "</svg>")


def busy_pod(frame):
    """The pod with a small spinner at its shoulder."""
    return read("pod.svg").replace("</svg>", ring(frame, 59, 22, 9, 5) + "</svg>")


def claw(prongs):
    """One of the pod's claws from above its cuff, open or closed."""
    return ('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 32 32" width="32" height="32">'
            f'<g fill="none" stroke-linecap="round" stroke-linejoin="round">'
            f'<path d="{prongs}" stroke="{EDGE}" stroke-width="5"/>'
            f'<path d="{prongs}" stroke="{FILL}" stroke-width="2.2"/></g>'
            f'<rect x="10.5" y="3" width="11" height="8" rx="1.5" fill="{FILL}" stroke="{EDGE}" stroke-width="2"/>'
            f'<rect x="11.5" y="7.5" width="9" height="2" fill="#cd664d"/></svg>')


OPEN = "M13 12 L6 19 L8 27 M16 12 V26 M19 12 L26 19 L24 27"
CLOSED = "M13 12 L10 18 L14 25 M16 12 V22 M19 12 L22 18 L18 25"

# The arrows are drawn at the nominal size, a quarter smaller
# than the spinner and the claw.
SMALL = 1
# A whole pod is more to read than an arrow, so it is drawn larger.
POD = 1.45

# A drawing may be a list of frames, shown in turn.
# name: drawing, its width in units, hotspot in units, drawn size as a
# multiple of the nominal size, and the other names it goes by.
SHAPES = {
    "default": (read("pod.svg"), 72, (28, 1), POD,
                ["left_ptr", "arrow", "top_left_arrow",
                 "pointer", "hand", "hand1", "hand2", "pointing_hand",
                 # Over text too: the pod stays a pod.
                 "text", "xterm", "ibeam", "vertical-text"]),
    "ew-resize": (arrows([0]), 32, (16, 16), SMALL,
                  ["e-resize", "w-resize", "col-resize", "sb_h_double_arrow", "h_double_arrow",
                   "left_side", "right_side", "size_hor", "split_h"]),
    "ns-resize": (arrows([90]), 32, (16, 16), SMALL,
                  ["n-resize", "s-resize", "row-resize", "sb_v_double_arrow", "v_double_arrow",
                   "top_side", "bottom_side", "size_ver", "split_v"]),
    "nwse-resize": (arrows([45]), 32, (16, 16), SMALL,
                    ["nw-resize", "se-resize", "top_left_corner", "bottom_right_corner",
                     "bd_double_arrow", "size_fdiag"]),
    "nesw-resize": (arrows([-45]), 32, (16, 16), SMALL,
                    ["ne-resize", "sw-resize", "top_right_corner", "bottom_left_corner",
                     "fd_double_arrow", "size_bdiag"]),
    "move": (arrows([0, 90], SLIM), 32, (16, 16), SMALL,
             ["all-scroll", "all-resize", "fleur", "size_all"]),
    "wait": ([spinner(f) for f in range(FRAMES)], 32, (16, 16), 4 / 3, ["watch"]),
    "progress": ([busy_pod(f) for f in range(FRAMES)], 72, (28, 1), POD,
                 ["left_ptr_watch", "half-busy"]),
    "grab": (claw(OPEN), 32, (16, 16), 4 / 3, ["openhand"]),
    "grabbing": (claw(CLOSED), 32, (16, 16), 4 / 3, ["closedhand"]),
}


def pixels(svg, size):
    """The drawing at size x size as premultiplied BGRA bytes."""
    png = subprocess.run(["rsvg-convert", "-w", str(size), "-h", str(size)],
                         input=svg.encode(), check=True, capture_output=True).stdout
    raw = subprocess.run(["magick", "png:-", "-depth", "8", "BGRA:-"],
                         input=png, check=True, capture_output=True).stdout
    out = bytearray(raw)
    for i in range(0, len(out), 4):
        a = out[i + 3]
        if a != 255:
            out[i] = out[i] * a // 255
            out[i + 1] = out[i + 1] * a // 255
            out[i + 2] = out[i + 2] * a // 255
    return bytes(out)


def xcursor(svg, units, hotspot, oversize):
    frames = svg if isinstance(svg, list) else [svg]
    delay = DELAY if len(frames) > 1 else 0
    images = []
    for nominal in NOMINAL:
        size = round(nominal * oversize)
        hot = [round(h * size / units) for h in hotspot]
        header = struct.pack("<9I", 36, 0xFFFD0002, nominal, 1, size, size, hot[0], hot[1], delay)
        for frame in frames:
            images.append((nominal, header + pixels(frame, size)))
    position = 16 + 12 * len(images)
    data = struct.pack("<4sIII", b"Xcur", 16, 0x10000, len(images))
    for nominal, chunk in images:
        data += struct.pack("<III", 0xFFFD0002, nominal, position)
        position += len(chunk)
    return data + b"".join(chunk for _, chunk in images)


def main():
    out = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "cursor", "NieR-Pod")
    cursors = os.path.join(out, "cursors")
    os.makedirs(cursors, exist_ok=True)
    for old in os.listdir(cursors):
        os.remove(os.path.join(cursors, old))
    for name, (svg, units, hotspot, oversize, aliases) in SHAPES.items():
        with open(os.path.join(cursors, name), "wb") as f:
            f.write(xcursor(svg, units, hotspot, oversize))
        for alias in aliases:
            os.symlink(name, os.path.join(cursors, alias))
    with open(os.path.join(out, "index.theme"), "w") as f:
        f.write("[Icon Theme]\nName=NieR-Pod\nComment=A pod for a pointer\nInherits=Adwaita\n")
    print("Cursor theme ->", out)


if __name__ == "__main__":
    main()
