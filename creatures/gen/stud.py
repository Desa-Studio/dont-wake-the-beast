"""The stud tile, drawn by us: one square stud on white, to multiply a brick's colour by."""

from __future__ import annotations

from PIL import Image, ImageDraw, ImageFilter

WHITE = 255
SEAM = 214  # the line where two bricks meet
RIM = 176  # the dark side of the stud
LIP = 232  # the soft shade around it


def make_tile(size: int = 512) -> Image.Image:
    tile = Image.new("L", (size, size), WHITE)
    draw = ImageDraw.Draw(tile)
    inset = size * 9 // 32
    edge = max(2, size // 64)
    # The shade the stud casts, down and to the right.
    shade = Image.new("L", (size, size), WHITE)
    ImageDraw.Draw(shade).rounded_rectangle(
        (inset + edge, inset + edge, size - inset + edge * 2, size - inset + edge * 2),
        radius=size // 16,
        fill=LIP,
    )
    tile.paste(shade.filter(ImageFilter.GaussianBlur(edge)))
    draw = ImageDraw.Draw(tile)
    draw.rounded_rectangle(
        (inset, inset, size - inset, size - inset), radius=size // 16, fill=WHITE, outline=RIM, width=edge
    )
    draw.rectangle((0, 0, size - 1, size - 1), outline=SEAM, width=max(1, edge // 2))
    return tile.convert("RGB")
