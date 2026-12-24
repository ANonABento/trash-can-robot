"""Split cad/out/drill_template.svg into a Letter (or A4) PDF at 1:1 scale.

Usage: python tools/tile_template.py [--a4] [svg] [pdf]
Needs reportlab. The SVG is OpenSCAD's: one <path> of M/L/z polylines in mm.
Page 1 is instructions; then one page per tile with overlap, alignment
crosses, a 100 mm scale bar and a centre punch mark on every small hole.
"""
import math
import re
import sys
from pathlib import Path

from reportlab.lib.pagesizes import A4, letter
from reportlab.lib.units import mm
from reportlab.pdfgen import canvas

ROOT = Path(__file__).resolve().parent.parent
args = [a for a in sys.argv[1:] if not a.startswith("--")]
page = A4 if "--a4" in sys.argv else letter
src = Path(args[0]) if args else ROOT / "cad/out/drill_template.svg"
dst = Path(args[1]) if len(args) > 1 else ROOT / "cad/out/drill_template_tiled.pdf"

svg = src.read_text()
x0, y0, w, h = map(float, re.search(r'viewBox="([^"]+)"', svg).group(1).split())
loops = []
for d in re.findall(r'\sd="([^"]+)"', svg):
    for sub in re.split(r"M", d):
        pts = [tuple(map(float, p)) for p in re.findall(r"(-?[\d.]+),(-?[\d.]+)", sub)]
        if len(pts) > 1:
            loops.append(pts)

pw, ph = page[0] / mm, page[1] / mm
margin, overlap = 12, 10            # printers can't reach the edge; tiles share 10 mm
cw, ch = pw - 2 * margin, ph - 2 * margin - 14   # room for a label at the top
nx = max(1, math.ceil((w - overlap) / (cw - overlap)))
ny = max(1, math.ceil((h - overlap) / (ch - overlap)))
cw, ch = (w + (nx - 1) * overlap) / nx, (h + (ny - 1) * overlap) / ny   # neighbours share exactly `overlap`
stepx, stepy = cw - overlap, ch - overlap

c = canvas.Canvas(str(dst), pagesize=page)
c.setTitle("Drill template, 1:1")

# --- instructions page
lines = [
    "Drill template - print at 100% / Actual Size (NOT 'Fit to page')",
    "",
    f"{nx * ny} pages, {nx} across x {ny} down. Board is {w:.0f} mm across.",
    "",
    "1. Check scale: the 100 mm bar on each page must measure exactly 100 mm.",
    "   If not, reprint with scaling off.",
    "2. Trim each page along ONE overlapping edge (the grey 10 mm strips overlap).",
    "3. Line up the + crosses in the overlap strips and tape the pages together.",
    "4. Tape the sheet to the TOP of the board. The big circle = board edge;",
    "   the rear handle slot outline lines up with the real slot.",
    "5. Centre-punch every + mark through the paper, then drill.",
    "   Small holes (M3): 3.5 mm.  Ringed holes (can tabs, M4): 4.5 mm.",
    "   Countersink every hole from the top so no head sticks up under the can.",
    "   Unmarked tiny circles inside the PCB mounts are NOT drilled.",
    "   Filled-in areas are the outlines of parts mounted underneath -",
    "   only the holes get drilled.",
]
c.setFont("Helvetica-Bold", 13)
y = ph - 25
for i, t in enumerate(lines):
    c.setFont("Helvetica-Bold" if i == 0 else "Helvetica", 13 if i == 0 else 11)
    c.drawString(20 * mm, y * mm, t)
    y -= 7
c.showPage()


def to_page(px, py, ox, oy):
    """svg mm (y down) -> page points; tile origin (ox, oy) is its top-left in svg mm."""
    return (margin + px - ox) * mm, (ph - margin - 14 - (py - oy)) * mm


def cross(cx, cy, s, ox, oy):
    a, b = to_page(cx, cy, ox, oy)
    c.line(a - s * mm, b, a + s * mm, b)
    c.line(a, b - s * mm, a, b + s * mm)


names_y = ["top", "middle", "bottom"] if ny == 3 else ["top", "bottom"] if ny == 2 else [""]
names_x = ["left", "centre", "right"] if nx == 3 else ["left", "right"] if nx == 2 else [""]
for j in range(ny):
    for i in range(nx):
        ox, oy = x0 + i * stepx, y0 + j * stepy
        c.saveState()
        p = c.beginPath()
        p.rect(margin * mm, (ph - margin - 14 - ch) * mm, cw * mm, ch * mm)
        c.clipPath(p, stroke=0, fill=0)
        # overlap strips shaded
        c.setFillGray(0.9)
        if i > 0: c.rect(margin * mm, (ph - margin - 14 - ch) * mm, overlap * mm, ch * mm, stroke=0, fill=1)
        if i < nx - 1: c.rect((margin + cw - overlap) * mm, (ph - margin - 14 - ch) * mm, overlap * mm, ch * mm, stroke=0, fill=1)
        if j > 0: c.rect(margin * mm, (ph - margin - 14 - overlap) * mm, cw * mm, overlap * mm, stroke=0, fill=1)
        if j < ny - 1: c.rect(margin * mm, (ph - margin - 14 - ch) * mm, cw * mm, overlap * mm, stroke=0, fill=1)
        c.setFillGray(0)
        c.setLineWidth(0.5)
        for pts in loops:
            pa = c.beginPath()
            pa.moveTo(*to_page(*pts[0], ox, oy))
            for q in pts[1:]:
                pa.lineTo(*to_page(*q, ox, oy))
            pa.close()
            c.drawPath(pa, stroke=1, fill=0)
            xs, ys = [q[0] for q in pts], [q[1] for q in pts]
            dx, dy = max(xs) - min(xs), max(ys) - min(ys)
            if 3 < dx < 10 and 3 < dy < 10 and abs(dx - dy) < 1.5:   # a round board hole: punch mark (2.8 mm = PCB screw into the part, not the board)
                cross((max(xs) + min(xs)) / 2, (max(ys) + min(ys)) / 2, 3, ox, oy)
        # alignment crosses every 40 mm along the overlap strips
        c.setStrokeColorRGB(0.8, 0, 0)
        for k in range(-200, 201, 40):
            if i < nx - 1: cross(ox + cw - overlap / 2, k, 4, ox, oy)
            if i > 0: cross(ox + overlap / 2, k, 4, ox, oy)
            if j < ny - 1: cross(k, oy + ch - overlap / 2, 4, ox, oy)
            if j > 0: cross(k, oy + overlap / 2, 4, ox, oy)
        c.restoreState()
        c.rect(margin * mm, (ph - margin - 14 - ch) * mm, cw * mm, ch * mm)
        # label + scale bar above the tile
        c.setFont("Helvetica-Bold", 11)
        label = f"Page {j * nx + i + 1} of {nx * ny}: {names_y[j]} {names_x[i]}".strip()
        c.drawString(margin * mm, (ph - margin - 6) * mm, label + "   (view from TOP of board, 100% scale)")
        bx, by = (pw - margin - 100) * mm, (ph - margin - 11) * mm
        c.setLineWidth(1)
        c.line(bx, by, bx + 100 * mm, by)
        for t in (0, 50, 100):
            c.line(bx + t * mm, by - 1.5 * mm, bx + t * mm, by + 1.5 * mm)
        c.setFont("Helvetica", 7)
        c.drawCentredString(bx + 50 * mm, by + 2 * mm, "100 mm - check with a ruler")
        c.showPage()
c.save()
print(f"{nx * ny} tiles ({nx}x{ny}) + instructions -> {dst}")
