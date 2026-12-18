import json, platform, shutil, subprocess

h = platform.node() or "CachyOS-PC"
k = platform.release()
cpu = "Processor"
for l in open("/proc/cpuinfo"):
    if "model name" in l:
        cpu = l.split(":", 1)[1].strip()
        break

mem = {l.split(":")[0]: int(l.split()[1]) for l in open("/proc/meminfo") if ":" in l}
rt = round(mem.get("MemTotal", 0) / 1048576, 1)
st = round(mem.get("SwapTotal", 0) / 1048576, 1)

du = shutil.disk_usage("/")
used = round(du.used / 1073741824)
tot = round(du.total / 1073741824)
up = int(float(open("/proc/uptime").read().split()[0]) // 60)

gpu = "Graphics"
try:
    out = subprocess.check_output(["lspci"], text=True)
    for line in out.splitlines():
        if "VGA" in line or "3D" in line:
            gpu = line.split(":", 2)[-1].strip()
            if "NVIDIA" in gpu or "AMD" in gpu:
                break
except Exception:
    pass

print(json.dumps({
    "h": h,
    "k": k,
    "c": cpu,
    "g": gpu,
    "rm": f"{rt} ГБ".replace(".", ","),
    "rs": f"{st} ГБ".replace(".", ","),
    "dt": f"{used} ГБ / {tot} ГБ",
    "dr": round(du.used / max(1, du.total), 3),
    "u": f"{up // 60} ч {up % 60} мин"
}))
