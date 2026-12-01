"""Find the winter crossing in screenshots taken during an actual Android cold start."""
from pathlib import Path
from PIL import Image, ImageChops, ImageStat
from shutil import copyfile
import sys

reference = Image.open("game/assets/startup/winter_crossing.png").convert("RGB")
best_error = float("inf")
best_frame = None
for path in sorted(Path(sys.argv[1]).glob("*.png")):
    with Image.open(path) as capture:
        for frame in (capture, capture.transpose(Image.Transpose.ROTATE_90),
                      capture.transpose(Image.Transpose.ROTATE_270)):
            width, height = frame.size
            if width < height:
                continue
            scale = min(width / reference.width, height / reference.height)
            w, h = round(scale * reference.width), round(scale * reference.height)
            x, y = (width - w) // 2, (height - h) // 2
            area = frame.crop((x, y, x + w, y + h)).convert("RGB")
            size = (48, 27)
            error = sum(ImageStat.Stat(ImageChops.difference(
                area.resize(size, Image.Resampling.BOX),
                reference.resize(size, Image.Resampling.BOX))).mean) / 3
            if error < best_error:
                best_error, best_frame = error, path
print("Closest cold-start frame:", best_frame, "mean RGB error:", best_error)
if best_frame is None or best_error > 15:
    raise SystemExit("Winter artwork was not observed on the Android display")
copyfile(best_frame, "android-winter-start.png")
