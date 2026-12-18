import json
from pathlib import Path
wdir = Path.home() / "Pictures/wallpapers"
exts = {".jpg", ".jpeg", ".png", ".webp"}
walls = sorted([str(p) for p in wdir.iterdir() if p.is_file() and p.suffix.lower() in exts]) if wdir.exists() else []
(Path.home() / ".config/quickshell/settings/walls.json").write_text(json.dumps(walls, ensure_ascii=False))
