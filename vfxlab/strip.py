"""Photographs the Studio window every time the strip of the laboratory shows a new number, and puts the photos in a sheet.

    py vfxlab/strip.py watch <pid of Studio> <folder> <how many> [seconds]
    py vfxlab/strip.py sheet <folder> <out.png> <viewport, 1438x823> [columns] [width] [grey] [labels, with commas]
"""
import ctypes
import sys
import time
from ctypes import wintypes
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont, ImageGrab

MAGENTA, GREEN = (255, 0, 255), (0, 255, 0)
SQUARES = 12


def window_of(pid):
    """The biggest visible window of the process."""
    user = ctypes.windll.user32
    user.SetProcessDPIAware()
    found = []

    @ctypes.WINFUNCTYPE(wintypes.BOOL, wintypes.HWND, wintypes.LPARAM)
    def each(handle, _):
        owner = wintypes.DWORD()
        user.GetWindowThreadProcessId(handle, ctypes.byref(owner))
        if owner.value == pid and user.IsWindowVisible(handle):
            box = wintypes.RECT()
            user.GetWindowRect(handle, ctypes.byref(box))
            found.append(((box.right - box.left) * (box.bottom - box.top), handle))
        return True

    user.EnumWindows(each, 0)
    return max(found)[1]


def near(pixel, color):
    return all(abs(a - b) < 60 for a, b in zip(pixel[:3], color))


def find_strip(image):
    """Where the strip starts and how wide a square is: magenta, then green."""
    small = image.load()
    for y in range(image.height - 1, 0, -4):
        x = 0
        while x < image.width - 60:
            if near(small[x, y], MAGENTA):
                while x > 0 and near(small[x - 1, y], MAGENTA):
                    x -= 1
                end = x
                while end < image.width and near(small[end, y], MAGENTA):
                    end += 1
                side = end - x
                if 6 <= side <= 60 and near(small[min(end + side // 2, image.width - 1), y], GREEN):
                    top = y
                    while top > 0 and near(small[x + side // 2, top], MAGENTA):
                        top -= 1
                    return x, top + 1, side
            x += 5
    return None


def read(image, strip):
    x, top, side = strip
    pixels = image.load()
    bits = [pixels[x + side * i + side // 2, top + side // 2] for i in range(SQUARES)]
    if not (near(bits[0], MAGENTA) and near(bits[1], GREEN)):
        return None
    ones = [1 if sum(bit[:3]) > 380 else 0 for bit in bits[2:]]
    if sum(ones[:9]) % 2 != ones[9]:
        return None
    return sum(one << i for i, one in enumerate(ones[:9]))


def watch(pid, folder, count, seconds):
    folder.mkdir(parents=True, exist_ok=True)
    for old in folder.glob("[0-9]*.png"):
        old.unlink()
    handle, strip, seen, end = window_of(pid), None, set(), time.time() + seconds
    while time.time() < end and len(seen) < count:
        image = ImageGrab.grab(window=handle).convert("RGB")
        strip = strip or find_strip(image)
        number = read(image, strip) if strip else None
        if number is None:
            strip = None
        elif number and number not in seen:
            image.save(folder / f"{number:03}.png")
            seen.add(number)
        time.sleep(0.01)
    print(f"{len(seen)} of {count}", sorted(set(range(1, count + 1)) - seen))


def sheet(folder, out, viewport, columns=4, width=480, grey=False, labels=()):
    photos = sorted(folder.glob("[0-9]*.png"))
    left, top, side = find_strip(Image.open(photos[0]).convert("RGB"))
    wide, high = (int(n) for n in viewport.split("x"))
    # The strip sits in the lower left corner of the viewport; its own row is cut off.
    box = (left, top + side - high, left + wide, top)
    font = ImageFont.truetype("arialbd.ttf", max(14, width // 24))
    cells = []
    for index, photo in enumerate(photos):
        image = Image.open(photo).convert("RGB").crop(box)
        image = image.resize((width, width * image.height // image.width), Image.LANCZOS)
        if grey:
            image = image.convert("L").convert("RGB")
        if index < len(labels):
            draw = ImageDraw.Draw(image)
            draw.text((8, 5), labels[index], font=font, fill="white", stroke_width=3, stroke_fill="black")
        cells.append(image)
    high = cells[0].height
    rows = -(-len(cells) // columns)
    page = Image.new("RGB", (columns * (width + 6) - 6, rows * (high + 6) - 6), (24, 24, 28))
    for index, cell in enumerate(cells):
        page.paste(cell, (index % columns * (width + 6), index // columns * (high + 6)))
    Path(out).parent.mkdir(parents=True, exist_ok=True)
    page.save(out)
    print(out, page.size)


if __name__ == "__main__":
    order, *rest = sys.argv[1:]
    if order == "watch":
        watch(int(rest[0]), Path(rest[1]), int(rest[2]), float(rest[3]) if len(rest) > 3 else 60)
    else:
        extra = [word for word in rest[5:] if word != "grey"]
        sheet(Path(rest[0]), rest[1], rest[2], int(rest[3]) if len(rest) > 3 else 4,
              int(rest[4]) if len(rest) > 4 else 480, "grey" in rest[5:], extra[0].split(",") if extra else ())
