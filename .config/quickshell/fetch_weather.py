#!/usr/bin/env python3
import json, urllib.request
from pathlib import Path

lat, lon = 53.6246, 55.9501
base_api = "https://" + "api." + "open-meteo" + ".com/v1/forecast"
url = f"{base_api}?latitude={lat}&longitude={lon}&current=temperature_2m,weather_code"

req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0"})
cur = json.loads(urllib.request.urlopen(req, timeout=6).read())["current"]
t = round(cur["temperature_2m"])
c = int(cur["weather_code"])

ru_desc = "Ясно" if c == 0 else ("Облачно" if c <= 2 else ("Пасмурно" if c == 3 else ("Туман" if c <= 48 else ("Дождь" if c <= 67 else ("Снежок" if c in (71, 85) else ("Снег" if (c <= 77 or c >= 85) else "Осадки"))))))
wp = Path.home() / ".config/quickshell/weather.json"
old_d = {}
try: old_d = json.loads(wp.read_text())
except Exception: pass
old_d.update({"temp": f"{t}°C", "desc": ru_desc, "code": c})
wp.write_text(json.dumps(old_d, ensure_ascii=False))
print(f"{t}|{c}")
