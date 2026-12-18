import json, re, urllib.request
from pathlib import Path

OWNER = "horilover333"
NAME = "horilover-niri-dots"
API_HOST = "api." + "github.com"
RAW_HOST = "raw." + "githubusercontent.com"

v_path = Path.home() / ".config/quickshell/version.json"
local_v, local_sha = "1.0.11", ""
if v_path.exists():
    try:
        d = json.loads(v_path.read_text())
        local_v = str(d.get("version", "1.0.11"))
        local_sha = str(d.get("commit", ""))
    except Exception:
        pass

def fetch(url):
    req = urllib.request.Request(url, headers={"User-Agent": "HoriLover-Niri-OTA"})
    with urllib.request.urlopen(req, timeout=10) as r:
        return r.read().decode("utf-8")

def v_tuple(v):
    nums = [int(x) for x in re.findall(r"\d+", v)]
    while len(nums) < 3:
        nums.append(0)
    return tuple(nums)

remote_v, remote_sha, notes = local_v, "", []
has_update = False

try:
    c_url = f"https://{API_HOST}/repos/{OWNER}/{NAME}/commits/main"
    c_data = json.loads(fetch(c_url))
    remote_sha = c_data.get("sha", "")[:7]
    c_msg = c_data.get("commit", {}).get("message", "").splitlines()[0]

    try:
        vj_url = f"https://{RAW_HOST}/{OWNER}/{NAME}/main/version.json"
        vj = json.loads(fetch(vj_url))
        remote_v = str(vj.get("version", local_v))
        notes = [f"• {x}" if not str(x).startswith("•") else str(x) for x in vj.get("changelog", [])]
    except Exception:
        rd_url = f"https://{RAW_HOST}/{OWNER}/{NAME}/main/README.md"
        rd = fetch(rd_url)
        m = re.search(r"version\s+([0-9]+(?:\.[0-9]+)*)", rd, re.I)
        if m:
            remote_v = m.group(1)

    if v_tuple(remote_v) > v_tuple(local_v):
        has_update = True
    elif local_sha and remote_sha and local_sha != remote_sha and v_tuple(remote_v) >= v_tuple(local_v):
        has_update = True

    if not notes:
        notes = [
            f"• Репозиторий: {OWNER}/{NAME} (коммит {remote_sha})",
            f"• Последнее изменение: {c_msg}",
            "• Нативное OTA-обновление без открытия терминала"
        ]
except Exception as e:
    notes = [f"• Ошибка связи с GitHub ({OWNER}/{NAME}): {e}"]

print(json.dumps({
    "local": local_v,
    "remote": remote_v if has_update else local_v,
    "sha": remote_sha,
    "has_update": has_update,
    "notes": notes[:8]
}, ensure_ascii=False))
