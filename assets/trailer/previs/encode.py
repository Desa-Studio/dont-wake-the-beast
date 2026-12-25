"""Runs inside Blender: frames and sound to a film. encode.py -- <folder> <sound.wav> <out.mp4> [fps] [crf as HIGH|PERC_LOSSLESS|MEDIUM]"""
import os, sys
import bpy
folder, sound, out = sys.argv[sys.argv.index("--") + 1:][:3]
more = sys.argv[sys.argv.index("--") + 4:]
s = bpy.context.scene
names = sorted(n for n in os.listdir(folder) if n.endswith(".png"))
editor = s.sequence_editor_create()
strips = editor.strips if hasattr(editor, "strips") else editor.sequences
strip = strips.new_image("Frames", os.path.join(folder, names[0]), 1, 1)
for n in names[1:]:
    strip.elements.append(n)
strip.frame_final_duration = len(names)
if sound != "-":
    strips.new_sound("Sound", sound, 2, 1)
image = bpy.data.images.load(os.path.join(folder, names[0]))
s.render.resolution_x, s.render.resolution_y, s.render.resolution_percentage = *image.size, 100
s.render.fps, s.frame_start, s.frame_end = int(more[0]) if more else 24, 1, len(names)
s.view_settings.view_transform = "Standard"
try:
    s.render.image_settings.media_type = "VIDEO"
except Exception as e:  # noqa: BLE001
    print("media_type", e)
s.render.image_settings.file_format = "FFMPEG"
f = s.render.ffmpeg
f.format, f.codec, f.constant_rate_factor, f.ffmpeg_preset = "MPEG4", "H264", more[1] if len(more) > 1 else "HIGH", "GOOD"
f.gopsize, f.audio_codec, f.audio_bitrate = 12, "AAC", 192
s.render.filepath = out
s.render.use_file_extension = False
bpy.ops.render.render(animation=True)
print("GEN_OK", os.path.getsize(out), len(names))
