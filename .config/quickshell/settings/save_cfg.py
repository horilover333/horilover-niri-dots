import sys
from pathlib import Path

if len(sys.argv) > 1:
    (Path.home() / ".config/quickshell/settings.json").write_text(sys.argv[1])
