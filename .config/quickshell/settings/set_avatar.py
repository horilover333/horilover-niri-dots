import shutil, subprocess, sys
from pathlib import Path

src = Path(sys.argv[1]) if len(sys.argv) > 1 else None
dst = Path.home() / ".config/quickshell/avatar.png"
if src and src.exists():
    # Пробуем красиво обрезать в квадрат 512x512 через magick/convert, иначе копируем напрямую
    r = subprocess.run(["magick", str(src), "-resize", "512x512^", "-gravity", "center", "-extent", "512x512", str(dst)], stderr=subprocess.DEVNULL)
    if r.returncode != 0:
        shutil.copy2(src, dst)
