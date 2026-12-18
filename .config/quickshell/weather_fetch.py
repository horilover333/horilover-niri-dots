import json, os, urllib.request, urllib.parse

cfg_path = os.path.expanduser("~/.config/quickshell/weather.json")
city = "Sterlitamak"
api_key = ""

if os.path.exists(cfg_path):
    try:
        c = json.load(open(cfg_path))
        city = c.get("city", "").strip() or "Sterlitamak"
        api_key = c.get("api_key", "").strip()
    except Exception:
        pass

def req_json(url, headers=None):
    h = {"User-Agent": "Mozilla/5.0", "Accept": "application/json"}
    if headers:
        h.update(headers)
    r = urllib.request.Request(url, headers=h)
    with urllib.request.urlopen(r, timeout=2.5) as resp:
        return json.loads(resp.read().decode("utf-8"))

# Получаем точные координаты выбранного города (для Gismeteo и резерва)
lat, lon = 53.6246, 55.9501
try:
    g_host = "geocoding-api." + "open-meteo.com"
    gd = req_json("https://" + g_host + "/v1/search?" + urllib.parse.urlencode({"name": city, "count": 1, "language": "ru"}))
    if gd.get("results"):
        lat = gd["results"][0]["latitude"]
        lon = gd["results"][0]["longitude"]
except Exception:
    pass

temp = None
desc = ""
icon = ""

if api_key:
    # 1) OpenWeatherMap (32-символьный hex ключ)
    try:
        ow_host = "api." + "openweathermap.org"
        d = req_json("https://" + ow_host + "/data/2.5/weather?" + urllib.parse.urlencode({
            "q": city, "appid": api_key, "units": "metric", "lang": "ru"
        }))
        temp = round(d["main"]["temp"])
        desc = d["weather"][0]["description"].capitalize()
        wid = int(d["weather"][0]["id"])
        if wid == 800: icon = ""
        elif 600 <= wid < 700: icon = ""
        elif 200 <= wid < 600: icon = ""
        else: icon = ""
    except Exception:
        pass

    # 2) WeatherAPI.com
    if temp is None:
        try:
            wa_host = "api." + "weatherapi.com"
            d = req_json("https://" + wa_host + "/v1/current.json?" + urllib.parse.urlencode({
                "key": api_key, "q": city, "lang": "ru"
            }))["current"]
            temp = round(d["temp_c"])
            desc = d["condition"]["text"]
            low = desc.lower()
            if "ясн" in low or "солн" in low: icon = ""
            elif "снег" in low or "метел" in low: icon = ""
            elif "дожд" in low or "лив" in low: icon = ""
            else: icon = ""
        except Exception:
            pass

    # 3) Gismeteo API v2 (официальный заголовок X-Gismeteo-Token)
    if temp is None:
        try:
            gm_host = "api." + "gismeteo.net"
            d = req_json("https://" + gm_host + "/v2/weather/current/?" + urllib.parse.urlencode({
                "latitude": lat, "longitude": lon, "lang": "ru"
            }), {"X-Gismeteo-Token": api_key})["response"]
            temp = round(d["temperature"]["air"]["C"])
            desc = d["description"]["full"]
            low = desc.lower()
            if "ясн" in low: icon = ""
            elif "снег" in low: icon = ""
            elif "дожд" in low: icon = ""
            else: icon = ""
        except Exception:
            pass

    pass

# Если поле ключа пустое — бесплатная синхронизация Open-Meteo по координатам города
if temp is None:
    try:
        om_host = "api." + "open-meteo.com"
        md = req_json("https://" + om_host + "/v1/forecast?" + urllib.parse.urlencode({
            "latitude": lat, "longitude": lon, "current": "temperature_2m,weather_code"
        }))["current"]
        temp = round(md["temperature_2m"])
        c = int(md["weather_code"])
        if c == 0: desc, icon = "Ясно", ""
        elif c <= 3: desc, icon = "Облачно", ""
        elif c <= 48: desc, icon = "Туман", ""
        elif c <= 67: desc, icon = "Дождь", ""
        elif c <= 77 or c >= 85: desc, icon = "Снег", ""
        else: desc, icon = "Осадки", ""
    except Exception as e:
        print(json.dumps({"temp": "--°C", "desc": "Нет сети", "icon": ""}, ensure_ascii=False))
        raise SystemExit(0)

print(json.dumps({"temp": f"{temp}°C", "desc": desc, "icon": icon}, ensure_ascii=False))
