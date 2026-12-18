import json, shutil, subprocess, sys, tarfile, tempfile, time, urllib.request
from pathlib import Path

OWNER = "horilover333"
NAME = "horilover-niri-dots"
DL_HOST = "codeload." + "github.com"
TAR_URL = f"https://{DL_HOST}/{OWNER}/{NAME}/tar.gz/refs/heads/main"

HOME = Path.home()
CFG = HOME / ".config"
QS = CFG / "quickshell"

def emit(pct, step, done=False, err=""):
    print(json.dumps({"pct": pct, "step": step, "done": done, "err": err}, ensure_ascii=False), flush=True)

try:
    emit(6, f"Подключение к {OWNER}/{NAME}...")
    tmp = Path(tempfile.mkdtemp(prefix="horilover_ota_"))
    archive = tmp / "release.tar.gz"

    req = urllib.request.Request(TAR_URL, headers={"User-Agent": "HoriLover-Niri-OTA"})
    with urllib.request.urlopen(req, timeout=40) as resp, open(archive, "wb") as out:
        total = int(resp.headers.get("Content-Length") or 4_500_000)
        got = 0
        while True:
            chunk = resp.read(32768)
            if not chunk:
                break
            out.write(chunk)
            got += len(chunk)
            pct = min(54, 8 + int((got / max(1, total)) * 46))
            emit(pct, f"Загрузка обновления... {round(got / 1048576, 2)} МБ")

    emit(60, "Распаковка horilover-niri-dots...")
    with tarfile.open(archive, "r:gz") as tar:
        tar.extractall(tmp)

    root = next(p for p in tmp.iterdir() if p.is_dir())

    # Пакеты обновляются ТОЛЬКО если ты сам указал их в своём релизе (version.json или packages.txt)
    pkgs = []
    vj_file = root / "version.json"
    if vj_file.exists():
        try:
            vd = json.loads(vj_file.read_text())
            if vd.get("update_system_packages") is True:
                pkgs = ["__FULL_SYU__"]
            elif isinstance(vd.get("packages"), list):
                pkgs = [str(x).strip() for x in vd["packages"] if str(x).strip()]
        except Exception:
            pass
    pkg_txt = root / "packages.txt"
    if pkg_txt.exists() and not pkgs:
        pkgs = [x.strip() for x in pkg_txt.read_text().splitlines() if x.strip() and not x.startswith("#")]

    if pkgs:
        emit(70, "Обновление системных пакетов релиза...")
        if pkgs == ["__FULL_SYU__"]:
            subprocess.run(["pkexec", "pacman", "-Syu", "--noconfirm"], check=False)
        else:
            subprocess.run(["pkexec", "pacman", "-S", "--needed", "--noconfirm", *pkgs], check=False)

    emit(82, "Обновление файлов .config (личные настройки сохранены)...")
    keep = {}
    for fname in ("avatar.png", "settings.json", "weather.json", "dnd.state", "lang.state"):
        fp = QS / fname
        if fp.exists():
            keep[fname] = fp.read_bytes()

    src_cfg = root / ".config"
    if src_cfg.exists():
        for item in src_cfg.iterdir():
            dst = CFG / item.name
            if item.is_dir():
                shutil.copytree(item, dst, dirs_exist_ok=True)
            else:
                shutil.copy2(item, dst)

    for folder in (QS, CFG / "niri"):
        if folder.exists():
            for fp in folder.rglob("*"):
                if fp.is_file() and fp.suffix in (".qml", ".py", ".sh", ".kdl", ".json"):
                    try:
                        txt = fp.read_text(encoding="utf-8")
                        if "/home/infinityx" in txt:
                            fp.write_text(txt.replace("/home/infinityx", str(HOME)), encoding="utf-8")
                    except Exception:
                        pass
                if fp.is_file() and fp.suffix in (".py", ".sh"):
                    try:
                        fp.chmod(0o755)
                    except Exception:
                        pass

    for fname, raw in keep.items():
        (QS / fname).write_bytes(raw)

    new_ver = sys.argv[1] if len(sys.argv) > 1 else "1.0.11"
    new_sha = sys.argv[2] if len(sys.argv) > 2 else ""
    (QS / "version.json").write_text(json.dumps({
        "repo": f"{OWNER}/{NAME}",
        "version": new_ver,
        "commit": new_sha
    }, indent=2))

    shutil.rmtree(tmp, ignore_errors=True)
    time.sleep(0.4)
    emit(100, "Готово! Перезагрузка оболочки...", done=True)
except Exception as e:
    emit(0, "Ошибка установки", done=False, err=str(e))
