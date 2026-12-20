"""Trial P6: from what Studio recorded to the pictures of the document.

Usage (from creatures/):
    py ../specs/002-generador-de-criaturas/trials/P6-respirar-y-despertar/frames.py

It reads creatures/out/p6/: `video/<name>/video.mp4` and `pts.json`, the recordings the Studio
MCP's video_capture made in Play (breath12, breath40, wake35, wake215), and `captures/*.jpg`, its
screen captures. It writes, beside this file, the frame strips of the wake-up, the pictures of
the breath and the GIFs, and prints what it measured on them.

Nothing here is drawn or blended: every picture is a crop of a frame the engine painted. The
frames of a video are taken out by Blender, which is the only thing on this PC that reads one;
the same file runs inside it for that:
    blender -b --factory-startup --python frames.py -- <video.mp4> <folder>
"""

import json
import sys
from pathlib import Path

try:
    import bpy
except ImportError:  # outside Blender: the half that cuts and puts together
    bpy = None

HERE = Path(__file__).resolve().parent
GESTURES = {
    "A": "A · el de hoy: se levanta sacudiendo la cabeza 14°",
    "B": "B · empujón: en 0,2 s el cuerpo sube 0,27 studs y el hocico 6°",
    "C": "C · respingo: dos claves quieta con la cabeza 20° arriba",
}
VIEWS = (("wake35", "de frente, tres cuartos (35°)", ""), ("wake215", "de atrás, tres cuartos (215°)", "-atras"))
# Frames of the video after the one of the swap; a video has 30 a second.
STEPS = (-1, 0, 1, 2, 3, 4, 5, 6, 9, 12, 18, 30)
PER_ROW = 6
# What is cut out of a frame of a video (1424 x 816) and of a screen capture (1438 x 823): the
# beast in the middle, 12 studs away, without the buttons of the lab's interface.
VIDEO_BOX = (492, 190, 932, 550)
CAPTURE_BOX = (500, 232, 940, 592)
FAR_BOX = (610, 322, 830, 502)
# Where the lamp of harness.luau is in a frame of a video: magenta while the pieces are shown.
LAMP = (304, 64, 324, 84)
INK, PAPER = (30, 30, 30), (236, 236, 230)


# ---------------------------------------------------------------- inside Blender


def inside_blender(video: str, out: str) -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    editor = scene.sequence_editor_create()
    strips = editor.strips if hasattr(editor, "strips") else editor.sequences
    strip = strips.new_movie("video", video, channel=1, frame_start=1)
    scene.render.fps = max(1, round(strip.fps))
    scene.render.fps_base = scene.render.fps / strip.fps
    element = strip.elements[0]
    scene.render.resolution_x, scene.render.resolution_y = element.orig_width, element.orig_height
    scene.render.resolution_percentage = 100
    scene.frame_start, scene.frame_end = 1, strip.frame_final_duration
    scene.render.image_settings.file_format = "JPEG"
    scene.render.image_settings.quality = 95
    scene.view_settings.view_transform = "Standard"
    scene.render.filepath = out + "/f_"
    bpy.ops.render.render(animation=True)
    print(f"FRAMES {strip.frame_final_duration}")
    print("GEN_OK")


# ---------------------------------------------------------------- outside Blender


def frames_of(name: str, root: Path):
    """The frames of a recording, taken out once, and the time of each in seconds."""
    from gen import blender

    folder = root / "video" / name
    kept = folder / "frames"
    if not kept.is_dir():
        kept.mkdir()
        blender.run(Path(__file__).resolve(), [str(folder / "video.mp4"), str(kept)], timeout=900.0)
    files = sorted(kept.glob("f_*.jpg"))
    times = [entry["pts"] / 90000.0 for entry in json.loads((folder / "pts.json").read_text(encoding="utf-8"))]
    return files, times


def font(size: int):
    from PIL import ImageFont

    for name in ("segoeui.ttf", "arial.ttf"):
        try:
            return ImageFont.truetype(name, size)
        except OSError:
            continue
    return ImageFont.load_default()


def swaps(files) -> tuple[list[int], list[int]]:
    """The frames in which the pieces come into view, and those in which they go again."""
    import numpy as np
    from PIL import Image

    lit = []
    for file in files:
        with Image.open(file) as image:
            r, g, b = np.asarray(image.crop(LAMP).convert("RGB")).reshape(-1, 3).mean(axis=0)
        lit.append(bool(r > 150 and b > 150 and g < 100))
    shown = [i for i in range(1, len(lit)) if lit[i] and not lit[i - 1]]
    gone = [i for i in range(1, len(lit)) if lit[i - 1] and not lit[i]]
    return shown, gone


def cut(file, box):
    from PIL import Image

    with Image.open(file) as image:
        return image.convert("RGB").crop(box)


def changed(before, after) -> float:
    """The share of a picture, in percent, whose pixels are clearly not what they were."""
    import numpy as np

    apart = np.abs(np.asarray(before).astype(np.int16) - np.asarray(after).astype(np.int16)).max(axis=2)
    return float((apart > 40).mean() * 100.0)


def wake(root: Path) -> None:
    from PIL import Image, ImageDraw

    recorded = {}
    for name, _, _ in VIEWS:
        files, times = frames_of(name, root)
        recorded[name] = (files, times, *swaps(files))
    scale, gap, label, title = 0.75, 6, 26, 44
    w = round((VIDEO_BOX[2] - VIDEO_BOX[0]) * scale)
    h = round((VIDEO_BOX[3] - VIDEO_BOX[1]) * scale)
    rows = len(STEPS) // PER_ROW
    for number, (gesture, caption) in enumerate(GESTURES.items()):
        sheet = Image.new(
            "RGB", (PER_ROW * (w + gap) + gap, title + len(VIEWS) * (label + rows * (h + label + gap)) + gap), PAPER
        )
        draw = ImageDraw.Draw(sheet)
        draw.text((gap, 8), f"Despertar · gesto {caption} · a 12 studs, la cámara 4,9 studs sobre el suelo",
                  fill=INK, font=font(22))  # fmt: skip
        top = title
        for name, view, suffix in VIEWS:
            files, times, shown, gone = recorded[name]
            swap = shown[number]
            draw.text((gap, top + 2), f"Vista {view}", fill=INK, font=font(18))
            top += label
            for index, step in enumerate(STEPS):
                x = gap + index % PER_ROW * (w + gap)
                y = top + index // PER_ROW * (h + label + gap)
                sheet.paste(cut(files[swap + step], VIDEO_BOX).resize((w, h), Image.LANCZOS), (x, y))
                after = round(1000 * (times[swap + step] - times[swap]))
                what = "dormida, último fotograma" if step < 0 else "cambio de malla" if step == 0 else f"+{after} ms"
                draw.text((x + 4, y + h + 2), what, fill=INK, font=font(17))
            top += rows * (h + label + gap)

            # How much of the picture changes from one frame to the next, round the swap.
            run = [cut(files[index], VIDEO_BOX) for index in range(swap - 4, swap + 10)]
            apart = [changed(run[index], run[index + 1]) for index in range(len(run) - 1)]
            back = changed(cut(files[gone[number] - 1], VIDEO_BOX), cut(files[gone[number]], VIDEO_BOX))
            print(f"CHANGE {gesture} {name}: asleep {' '.join(f'{v:.2f}' for v in apart[:3])} | swap {apart[3]:.2f} | "
                  f"after {' '.join(f'{v:.2f}' for v in apart[4:])} | back to sleep {back:.2f}  (% of the picture)")  # fmt: skip

            # The GIF: its last second asleep, the swap, Awake and what it then stands, as recorded.
            first, last = swap - 30, gone[number] - 1
            pictures = [cut(files[index], VIDEO_BOX) for index in range(first, last + 1)]
            spans = [max(20, round(1000 * (times[index + 1] - times[index]))) for index in range(first, last + 1)]
            spans[-1] = 700
            gif(pictures, spans, HERE / f"p6-despertar-{gesture}{suffix}.gif")
        sheet.save(HERE / f"p6-despertar-{gesture}.png")
        print(f"STRIP {HERE / f'p6-despertar-{gesture}.png'} {sheet.size}")

    # The three gestures side by side, in step from the frame of the swap.
    files, times, shown, gone = recorded[VIEWS[0][0]]
    length = min(gone[number] - shown[number] for number in range(len(GESTURES))) + 30
    small = (330, 270)
    pictures = []
    for index in range(length):
        row = Image.new("RGB", (len(GESTURES) * (small[0] + 4) - 4, small[1] + 24), PAPER)
        draw = ImageDraw.Draw(row)
        for number, gesture in enumerate(GESTURES):
            frame = cut(files[shown[number] - 30 + index], VIDEO_BOX).resize(small, Image.LANCZOS)
            row.paste(frame, (number * (small[0] + 4), 24))
            draw.text((number * (small[0] + 4) + 4, 1), f"Gesto {gesture}", fill=INK, font=font(16))
        pictures.append(row)
    gif(pictures, [33] * (length - 1) + [700], HERE / "p6-despertar-ABC.gif")


def gif(pictures, spans, path: Path) -> None:
    from PIL import Image

    # One palette for the whole GIF, from a picture early on and one late: no flicker of colours.
    sample = Image.new("RGB", (pictures[0].width, pictures[0].height * 2))
    sample.paste(pictures[0], (0, 0))
    sample.paste(pictures[-1], (0, pictures[0].height))
    palette = sample.quantize(colors=200, method=Image.MEDIANCUT, dither=Image.NONE)
    frames = [picture.quantize(palette=palette, dither=Image.NONE) for picture in pictures]
    frames[0].save(path, save_all=True, append_images=frames[1:], duration=spans, loop=0, optimize=False)
    print(f"GIF {path} {len(frames)} frames, {path.stat().st_size // 1024} KB")


def breath(root: Path) -> None:
    import numpy as np
    from PIL import Image, ImageDraw

    for studs, box, zoom in ((12, CAPTURE_BOX, 1.5), (40, FAR_BOX, 3.0)):
        rest = cut(root / "captures" / f"breath{studs}_rest.jpg", box)
        top = cut(root / "captures" / f"breath{studs}_top.jpg", box)
        # Where the two differ, in magenta over the picture at rest, washed out.
        apart = np.abs(np.asarray(rest).astype(np.int16) - np.asarray(top).astype(np.int16)).max(axis=2) > 40
        washed = (np.asarray(rest).astype(np.float32) * 0.45 + 255 * 0.55).astype(np.uint8)
        washed[apart] = (230, 0, 200)
        w, h = round(rest.width * zoom), round(rest.height * zoom)
        gap, label = 6, 28
        sheet = Image.new("RGB", (3 * (w + gap) + gap, 40 + h + label + gap), PAPER)
        draw = ImageDraw.Draw(sheet)
        share = f"{apart.mean() * 100:.2f}".replace(".", ",")
        draw.text((gap, 8), f"Respirar por tamaño · a {studs} studs · cada píxel de la captura, "
                  f"{f'{zoom:g}'.replace('.', ',')} de esta imagen", fill=INK, font=font(22))  # fmt: skip
        captions = ("en reposo", "en lo alto de la respiración (2,5 % más alta, 1,5 % más ancha)",
                    f"en magenta, lo que cambia entre las dos: {share} % de la imagen")  # fmt: skip
        for index, picture in enumerate((rest, top, Image.fromarray(washed))):
            x = gap + index * (w + gap)
            sheet.paste(picture.resize((w, h), Image.LANCZOS if index < 2 else Image.NEAREST), (x, 40))
            draw.text((x + 4, 40 + h + 2), captions[index], fill=INK, font=font(17))
        sheet.save(HERE / f"p6-respira-{studs}.png")
        print(f"BREATH {studs}: {apart.mean() * 100:.2f} % of the picture changes; {HERE / f'p6-respira-{studs}.png'}")

        # What moved, measured on the captures: the highest row and the rightmost column of the
        # horn, which is the only yellow there is, and how many pixels it fills.
        def horn(picture):
            rgb = np.asarray(picture).astype(np.int16)
            lit = (rgb[..., 0] > 200) & (rgb[..., 1] > 200) & (rgb[..., 2] < 120)
            ys, xs = np.nonzero(lit)
            return int(ys.min()), int(xs.max()), int(lit.sum())

        print(f"  horn (top row, rightmost column, pixels): rest {horn(rest)}, top {horn(top)}")

        # One breath as it was recorded in Play, from the video.
        files, times = frames_of(f"breath{studs}", root)
        start = 30
        end = next(index for index in range(start, len(times)) if times[index] - times[start] >= 4.0)
        video_box = VIDEO_BOX if studs == 12 else (602, 318, 822, 498)
        pictures = [cut(files[index], video_box) for index in range(start, end)]
        if studs == 40:
            pictures = [picture.resize((picture.width * 2, picture.height * 2), Image.NEAREST) for picture in pictures]
        spans = [max(20, round(1000 * (times[index + 1] - times[index]))) for index in range(start, end)]
        gif(pictures, spans, HERE / f"p6-respira-{studs}.gif")


def others(root: Path) -> None:
    from PIL import Image, ImageDraw

    # The 40 of the cost runs.
    with Image.open(root / "captures" / "forty.jpg") as image:
        image.convert("RGB").resize((1150, 658), Image.LANCZOS).save(HERE / "p6-coste.png")

    # The fallback: the body in two meshes, of which only the trunk breathes.
    gap, label = 6, 28
    close = (430, 180, 1130, 700)
    parts = (
        ("split_rest_close.jpg", close, 1.0, "en reposo, a 4,5 studs"),
        ("split_top_close.jpg", close, 1.0, "en lo alto de la respiración, a 4,5 studs: grietas"),
        ("split_top_12.jpg", CAPTURE_BOX, 1.44, "en lo alto de la respiración, a 12 studs"),
    )
    pictures = []
    for file, box, zoom, _ in parts:
        picture = cut(root / "captures" / file, box)
        pictures.append(picture.resize((round(picture.width * zoom), round(picture.height * zoom)), Image.LANCZOS))
    height = max(picture.height for picture in pictures)
    sheet = Image.new("RGB", (sum(picture.width + gap for picture in pictures) + gap, 40 + height + label + gap), PAPER)
    draw = ImageDraw.Draw(sheet)
    draw.text((gap, 8), "El cuerpo partido: el tronco respira y el resto se queda quieto", fill=INK, font=font(22))
    x = gap
    for picture, (_, _, _, caption) in zip(pictures, parts):
        sheet.paste(picture, (x, 40))
        draw.text((x + 4, 40 + height + 2), caption, fill=INK, font=font(17))
        x += picture.width + gap
    sheet.save(HERE / "p6-partido.png")

    # The rising posture against the sleeping body, as export.py `look` painted them.
    size, shown = 512, 384
    columns = (("look_a.png", 0), ("look_a.png", 1), ("look_a.png", 2), ("look_b.png", 0), ("look_b.png", 1))
    rows = ("El cuerpo dormido", "Las piezas en la postura de levantarse", "Los dos a la vez")
    sheet = Image.new("RGB", (len(columns) * shown, len(rows) * (shown + label)), PAPER)
    draw = ImageDraw.Draw(sheet)
    for column, (file, at) in enumerate(columns):
        with Image.open(root / file) as image:
            for row, caption in enumerate(rows):
                cell = image.crop((at * size, row * size + 24, (at + 1) * size, (row + 1) * size))
                sheet.paste(cell.resize((shown, round(shown * cell.height / size)), Image.LANCZOS),
                            (column * shown, row * (shown + label) + label))  # fmt: skip
                if column == 0:
                    draw.text((6, row * (shown + label) + 2), caption, fill=INK, font=font(18))
    sheet.save(HERE / "p6-postura.png")
    print(f"OTHERS {HERE / 'p6-coste.png'}, p6-partido.png, p6-postura.png")


def main() -> None:
    sys.path.insert(0, str(Path.cwd()))
    root = Path("out/p6").resolve()
    wake(root)
    breath(root)
    others(root)


if bpy is not None:
    inside_blender(*sys.argv[sys.argv.index("--") + 1 :][:2])
elif __name__ == "__main__":
    main()
