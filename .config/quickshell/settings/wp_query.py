import subprocess
for c in (["awww", "query"], ["swww", "query"]):
    try:
        o = subprocess.check_output(c, text=True, stderr=subprocess.DEVNULL)
        if "image:" in o:
            print(o.split("image:", 1)[1].splitlines()[0].strip())
            break
    except Exception:
        pass
