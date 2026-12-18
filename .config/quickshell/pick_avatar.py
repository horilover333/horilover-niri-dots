#!/usr/bin/env python3
import os, subprocess, sys
from PIL import Image, ImageOps

dst = os.path.expanduser("~/.config/quickshell/avatar.png")

if len(sys.argv) > 1 and sys.argv[1] == "--reset":
    if os.path.exists(dst):
        os.remove(dst)
    print("reset")
    raise SystemExit(0)

if len(sys.argv) > 1 and os.path.isfile(sys.argv[1]):
    path = sys.argv[1]
else:
    start_dir = os.path.expanduser("~/Pictures/")
    if not os.path.isdir(start_dir):
        start_dir = os.path.expanduser("~/Downloads/")
    cmd = [
        "zenity", "--file-selection",
        "--title=Выбор аватарки профиля",
        "--filename=" + start_dir,
        "--file-filter=Изображения | *.png *.jpg *.jpeg *.webp *.gif *.bmp *.PNG *.JPG *.JPEG *.WEBP"
    ]
    res = subprocess.run(cmd, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL, text=True)
    if res.returncode != 0 or not res.stdout.strip():
        raise SystemExit(0)
    path = res.stdout.strip()

try:
    im = Image.open(path)
    im = ImageOps.exif_transpose(im).convert("RGBA")
    side = min(im.width, im.height)
    left = (im.width - side) // 2
    top = (im.height - side) // 2
    im = im.crop((left, top, left + side, top + side)).resize((512, 512), Image.Resampling.LANCZOS)
    im.save(dst, "PNG", optimize=True)
    print("ok")
except Exception as e:
    subprocess.Popen(["zenity", "--error", "--width=320", "--title=Ошибка изображения", f"--text=Не удалось открыть файл: {e}"])
    raise SystemExit(1)
