"""Tiny drawing kit on top of Pillow — precise pixels, real text, Hindi-safe.

Pillow with libraqm shapes Devanagari correctly (matras, conjuncts), so every
Hindi line in the marketing graphics is proper text, not an image of text.
"""
from __future__ import annotations

from PIL import Image, ImageDraw, ImageFilter, ImageFont

from brand import CYAN, FONTS, GOLD, INK, LINE, MUTED, TEXT

_CACHE: dict[tuple[str, int], ImageFont.FreeTypeFont] = {}


def font(name: str, size: int) -> ImageFont.FreeTypeFont:
    key = (name, size)
    if key not in _CACHE:
        _CACHE[key] = ImageFont.truetype(str(FONTS / name), size)
    return _CACHE[key]


def poppins(size: int, weight: str = "Regular") -> ImageFont.FreeTypeFont:
    return font(f"Poppins-{weight}.ttf", size)


def hindi(size: int, bold: bool = True) -> ImageFont.FreeTypeFont:
    return font(f"NotoSansDevanagari-{'Bold' if bold else 'Regular'}.ttf", size)


def canvas(w: int, h: int, glow: bool = True) -> tuple[Image.Image, ImageDraw.ImageDraw]:
    base = Image.new("RGB", (w, h), INK)
    if glow:
        layer = Image.new("RGB", (w, h), "#000000")
        g = ImageDraw.Draw(layer)
        g.ellipse([int(w * 0.55), -int(h * 0.35), int(w * 1.25), int(h * 0.42)], fill="#4a3708")
        g.ellipse([-int(w * 0.30), int(h * 0.68), int(w * 0.45), int(h * 1.35)], fill="#0c3a38")
        layer = layer.filter(ImageFilter.GaussianBlur(int(w * 0.11)))
        base = Image.blend(base, layer, 0.5)
    return base, ImageDraw.Draw(base)


def text(d, xy, s: str, f, fill=TEXT, anchor="la", spacing: int = 0) -> float:
    """Draw text; `spacing` adds tracking. Returns the width used."""
    if not s:
        return 0
    x, y = xy
    if spacing:
        for ch in s:
            d.text((x, y), ch, font=f, fill=fill, anchor=anchor)
            x += d.textlength(ch, font=f) + spacing
        return x - xy[0]
    d.text((x, y), s, font=f, fill=fill, anchor=anchor)
    return d.textlength(s, font=f)


def wrap(d, s: str, f, max_w: int) -> list[str]:
    words, lines, cur = s.split(), [], ""
    for word in words:
        trial = f"{cur} {word}".strip()
        if d.textlength(trial, font=f) <= max_w:
            cur = trial
        else:
            if cur:
                lines.append(cur)
            cur = word
    if cur:
        lines.append(cur)
    return lines


def para(d, xy, s: str, f, fill=TEXT, max_w: int = 800, lh: float = 1.45) -> int:
    x, y = xy
    for line in wrap(d, s, f, max_w):
        d.text((x, y), line, font=f, fill=fill)
        y += int(f.size * lh)
    return y


def rr(d, box, r: int, fill=None, outline=None, width: int = 1):
    d.rounded_rectangle(box, radius=r, fill=fill, outline=outline, width=width)


def rule(d, xy, w: int, colour=GOLD, fade: bool = True):
    """A 2px rule that fades out to the right — the brand's small detail."""
    x, y = xy
    steps = 60
    for i in range(steps):
        a = 1 - (i / steps) if fade else 1
        seg = w / steps
        col = tuple(int(c * a + 13 * (1 - a)) for c in _rgb(colour))
        d.rectangle([x + i * seg, y, x + (i + 1) * seg + 1, y + 2], fill=col)


def _rgb(hex_colour: str) -> tuple[int, int, int]:
    h = hex_colour.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def grad_box(d, box, c1, c2, r: int = 18):
    """Horizontal gradient inside a rounded box."""
    x0, y0, x1, y1 = box
    w, h = x1 - x0, y1 - y0
    strip = Image.new("RGB", (w, 1))
    for i in range(w):
        t = i / max(w - 1, 1)
        strip.putpixel((i, 0), tuple(int(a + (b - a) * t) for a, b in zip(_rgb(c1), _rgb(c2))))
    strip = strip.resize((w, h))
    mask = Image.new("L", (w, h), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, w - 1, h - 1], radius=r, fill=255)
    d._image.paste(strip, (x0, y0), mask)


def eye(d, cx: int, cy: int, r: int):
    """The mark: an eye that is also a lens."""
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=INK, outline=GOLD, width=max(3, r // 12))
    ring = int(r * 0.66)
    d.ellipse([cx - ring, cy - ring, cx + ring, cy + ring], outline=CYAN, width=max(2, r // 18))
    iris = int(r * 0.35)
    d.ellipse([cx - iris, cy - iris, cx + iris, cy + iris], fill=GOLD)
    pupil = int(r * 0.15)
    d.ellipse([cx - pupil, cy - pupil, cx + pupil, cy + pupil], fill=INK)
    d.ellipse([cx - int(r * 0.20), cy - int(r * 0.22), cx - int(r * 0.06), cy - int(r * 0.08)],
              fill="#ffffff")


def logo(d, xy, name: str, sub: str, dark: bool = True, size: int = 46):
    """Mark + two-line wordmark. Returns bottom y."""
    x, y = xy
    eye(d, x + size // 2, y + size // 2, size // 2)
    tx = x + size + 16
    d.text((tx, y + 2), name, font=poppins(int(size * 0.52), "ExtraBold"),
           fill=TEXT if dark else INK)
    d.text((tx, y + int(size * 0.58)), sub, font=poppins(max(14, int(size * 0.30))),
           fill=MUTED)
    return y + size


def pill(d, xy, label: str, f, fill=GOLD, fg=INK, pad=(16, 8), r=20):
    x, y = xy
    w = d.textlength(label, font=f) + pad[0] * 2
    h = f.size + pad[1] * 2
    rr(d, [x, y, x + w, y + h], r, fill=fill)
    d.text((x + pad[0], y + pad[1] - 1), label, font=f, fill=fg)
    return w, h


def tick(d, xy, size: int = 20, colour=CYAN):
    x, y = xy
    d.line([x, y + size * 0.5, x + size * 0.33, y + size * 0.82], fill=colour, width=3)
    d.line([x + size * 0.33, y + size * 0.82, x + size, y + size * 0.12], fill=colour, width=3)
