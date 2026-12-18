import glob, os, subprocess, time

# 1. Мгновенная нагрузка CPU (замер дельты за 0.15 сек, а не средняя с запуска ПК)
def read_cpu():
    p = open("/proc/stat").readline().split()[1:8]
    vals = [int(x) for x in p]
    idle = vals[3] + vals[4]
    return sum(vals), idle

t1, i1 = read_cpu()
time.sleep(0.15)
t2, i2 = read_cpu()
dt = max(1, t2 - t1)
cpu_pct = round((dt - (i2 - i1)) * 100 / dt)

# 2. Память (GiB)
mem_info = {}
for line in open("/proc/meminfo"):
    k, v = line.split(":", 1)
    mem_info[k.strip()] = int(v.strip().split()[0])
mem_total = mem_info.get("MemTotal", 16777216) / (1024 * 1024)
mem_avail = mem_info.get("MemAvailable", 8388608) / (1024 * 1024)
mem_used = max(0.1, mem_total - mem_avail)

# 3. Точная температура CPU (k10temp / zenpower / coretemp) и GPU (amdgpu / nvidia)
cpu_temp = None
gpu_temp = None
gpu_pct = 0

for hw in sorted(glob.glob("/sys/class/hwmon/hwmon*")):
    try:
        name = open(hw + "/name").read().strip().lower()
    except Exception:
        continue

    if name in ("k10temp", "zenpower", "zenpower3", "coretemp", "cpu_thermal"):
        # Ищем Tctl / Tdie / Package id 0, иначе берём максимум из temp*_input этого чипа
        temps = []
        for tf in sorted(glob.glob(hw + "/temp*_input")):
            try:
                val = int(open(tf).read().strip()) / 1000.0
                if 20.0 <= val <= 115.0:
                    lbl_file = tf.replace("_input", "_label")
                    lbl = open(lbl_file).read().strip().lower() if os.path.exists(lbl_file) else ""
                    if any(k in lbl for k in ("tctl", "tdie", "package")):
                        temps = [val]
                        break
                    temps.append(val)
            except Exception:
                pass
        if temps:
            cpu_temp = round(max(temps))

    elif name in ("amdgpu", "radeon", "nouveau"):
        for tf in sorted(glob.glob(hw + "/temp*_input")):
            try:
                val = int(open(tf).read().strip()) / 1000.0
                if 15.0 <= val <= 120.0:
                    gpu_temp = round(val)
                    break
            except Exception:
                pass

# Проверяем NVIDIA (nvidia-smi), если стоит карта NVIDIA
try:
    nv = subprocess.check_output(
        ["nvidia-smi", "--query-gpu=temperature.gpu,utilization.gpu", "--format=csv,noheader,nounits"],
        stderr=subprocess.DEVNULL, timeout=1.5
    ).decode().strip().splitlines()[0]
    gt, gp = [int(x.strip()) for x in nv.split(",")]
    gpu_temp, gpu_pct = gt, gp
except Exception:
    for bf in glob.glob("/sys/class/drm/card*/device/gpu_busy_percent"):
        try:
            gpu_pct = int(open(bf).read().strip())
            break
        except Exception:
            pass

# Если процессорный драйвер назван нестандартно (напр. nct6775 / gigabyte_waterforce), берём реалистичный датчик > 28°C кроме acpitz
if cpu_temp is None:
    fallback = []
    for hw in glob.glob("/sys/class/hwmon/hwmon*"):
        try:
            n = open(hw + "/name").read().strip().lower()
            if n in ("acpitz", "nvme", "spd5118"):
                continue
            for tf in glob.glob(hw + "/temp*_input"):
                v = int(open(tf).read().strip()) / 1000.0
                if 26.0 <= v <= 105.0:
                    fallback.append(v)
        except Exception:
            pass
    cpu_temp = round(max(fallback)) if fallback else 40

if gpu_temp is None:
    gpu_temp = cpu_temp

# 4. Звук, Аптайм и Диск
try:
    vol = subprocess.check_output(["wpctl", "get-volume", "@DEFAULT_AUDIO_SINK@"], timeout=1).decode().strip()
except Exception:
    vol = "Volume: 1.00"

up_sec = int(float(open("/proc/uptime").read().split()[0]))
d, rem = divmod(up_sec, 86400)
h, rem = divmod(rem, 3600)
m = rem // 60
up_parts = []
if d > 0: up_parts.append(f"{d}д")
if h > 0: up_parts.append(f"{h}ч")
up_parts.append(f"{m}м")
up_str = " ".join(up_parts)

st = os.statvfs("/")
disk_total = (st.f_blocks * st.f_frsize) / (1024 ** 3)
disk_free = (st.f_bavail * st.f_frsize) / (1024 ** 3)
disk_used = round(disk_total - disk_free)
disk_pct = round((disk_total - disk_free) * 100 / max(1, disk_total))

print(f"{cpu_pct}|{mem_used:.1f}|{mem_total:.1f}|{vol}|{up_str}|{cpu_temp}|{disk_used}|{disk_pct}|{gpu_temp}|{gpu_pct}")

