import json
from pathlib import Path

exts = {".png", ".jpg", ".jpeg", ".webp"}
pics = Path.home() / "Pictures"
imgs = [str(x) for x in sorted(pics.rglob("*")) if x.is_file() and x.suffix.lower() in exts] if pics.exists() else []
print(json.dumps(imgs[:18]))
