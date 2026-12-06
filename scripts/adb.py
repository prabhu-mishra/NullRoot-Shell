#!/usr/bin/env python3
"""NullRoot-Shell: Android devices over ADB (Control centre → Android).

  adb.py state                     JSON: tools found, devices, emulators (AVDs)
  adb.py pair <host:port> <code>   wireless debugging: pair (Android 11+)
  adb.py connect <host:port>       connect to a paired / tcpip device
  adb.py disconnect <serial>
  adb.py wireless <serial>         USB device → Wi-Fi (adb tcpip 5555 + connect)
  adb.py install <serial> <apk>…   install (replace, allow downgrade)
  adb.py shot <serial>             screenshot → ~/Pictures/Screenshots, copied
  adb.py emulator <avd>            start an emulator
  adb.py qr                        a pairing QR (needs qrencode): name, password, png
  adb.py qrwait <name> <password>  wait for the phone that scanned it, pair, connect

adb comes from PATH, $ANDROID_HOME / $ANDROID_SDK_ROOT, or ~/Android/Sdk.
Every command prints one line of JSON: {"ok": bool, "msg": "..."} (state: the state).
"""
import glob
import json
import os
import re
import shutil
import subprocess
import sys
import time

HOME = os.path.expanduser("~")


def sdk_dirs():
    out = [os.environ.get(k) for k in ("ANDROID_HOME", "ANDROID_SDK_ROOT")]
    out += [os.path.join(HOME, "Android", "Sdk"), "/opt/android-sdk"]
    return [d for d in out if d and os.path.isdir(d)]


def tool(name, sub):
    p = shutil.which(name)
    if p:
        return p
    for d in sdk_dirs():
        c = os.path.join(d, sub, name)
        if os.access(c, os.X_OK):
            return c
    return ""


ADB = tool("adb", "platform-tools")
EMU = tool("emulator", "emulator")
SCRCPY = shutil.which("scrcpy") or ""


def run(args, timeout=8):
    try:
        r = subprocess.run(args, capture_output=True, text=True, timeout=timeout)
        return r.returncode, (r.stdout + r.stderr).strip()
    except subprocess.TimeoutExpired:
        return 1, "took too long"
    except OSError as e:
        return 1, str(e)


def adb(*args, serial=None, timeout=8):
    return run([ADB] + (["-s", serial] if serial else []) + list(args), timeout)


def say(ok, msg, **extra):
    print(json.dumps({"ok": ok, "msg": msg, **extra}))
    sys.exit(0 if ok else 1)


def prop(serial, name):
    code, out = adb("shell", "getprop", name, serial=serial, timeout=4)
    return out.strip() if code == 0 else ""


def battery(serial):
    code, out = adb("shell", "dumpsys", "battery", serial=serial, timeout=4)
    if code:
        return -1, False
    lvl = re.search(r"level:\s*(\d+)", out)
    plugged = re.search(r"(AC|USB|Wireless) powered:\s*true", out)
    return (int(lvl.group(1)) if lvl else -1), bool(plugged)


def devices():
    code, out = adb("devices", "-l", timeout=5)
    if code:
        return []
    res = []
    for line in out.splitlines()[1:]:
        parts = line.split()
        if len(parts) < 2 or parts[0] == "*":
            continue
        serial, state = parts[0], parts[1]
        info = dict(p.split(":", 1) for p in parts[2:] if ":" in p)
        kind = "emulator" if serial.startswith("emulator-") else "wifi" if ":" in serial or "._adb-tls-connect." in serial else "usb"
        d = {"serial": serial, "state": state, "kind": kind,
             "model": info.get("model", "").replace("_", " "), "battery": -1, "charging": False, "android": ""}
        if state == "device":
            d["name"] = prop(serial, "ro.product.marketname") or prop(serial, "ro.product.model") or d["model"] or serial
            d["maker"] = prop(serial, "ro.product.manufacturer").capitalize()
            d["android"] = prop(serial, "ro.build.version.release")
            d["battery"], d["charging"] = battery(serial)
        else:
            d["name"] = d["model"] or serial
        res.append(d)
    return res


def avds():
    if not EMU:
        return []
    code, out = run([EMU, "-list-avds"], 6)
    return [l for l in out.splitlines() if l and not l.startswith("INFO")] if code == 0 else []


def mdns():
    """[(name, service, host:port)] that adb sees on the network"""
    code, out = adb("mdns", "services", timeout=6)
    res = []
    for line in out.splitlines():
        parts = line.split()
        if len(parts) >= 3 and "_adb-tls" in parts[1]:
            res.append((parts[0], parts[1], parts[2]))
    return res


def main():
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    cmd, a = sys.argv[1], sys.argv[2:]
    if cmd == "state":
        print(json.dumps({"adb": ADB, "scrcpy": SCRCPY, "emulator": EMU,
                          "devices": devices() if ADB else [], "avds": avds()}))
        return
    if not ADB:
        say(False, "adb isn't installed")
    if cmd == "pair" and len(a) == 2:
        code, out = adb("pair", a[0], a[1], timeout=20)
        ok = code == 0 and "Successfully" in out
        say(ok, "Paired. Now connect with the IP and port shown under Wireless debugging." if ok else out.splitlines()[-1] if out else "Pairing failed")
    if cmd == "connect" and len(a) == 1:
        code, out = adb("connect", a[0], timeout=15)
        say(code == 0 and "connected" in out and "cannot" not in out, out or "Couldn't connect")
    if cmd == "disconnect" and len(a) == 1:
        code, out = adb("disconnect", a[0])
        say(code == 0, out)
    if cmd == "wireless" and len(a) == 1:
        s = a[0]
        code, out = adb("shell", "ip", "-f", "inet", "addr", "show", "wlan0", serial=s)
        m = re.search(r"inet (\d+\.\d+\.\d+\.\d+)", out)
        if not m:
            say(False, "The phone isn't on Wi-Fi")
        adb("tcpip", "5555", serial=s)
        time.sleep(2)
        code, out = adb("connect", m.group(1) + ":5555", timeout=15)
        say(code == 0 and "connected" in out, f"Connected over Wi-Fi ({m.group(1)}). You can unplug the cable." if "connected" in out else out)
    if cmd == "install" and len(a) >= 2:
        s, apks = a[0], a[1:]
        args = ["install-multiple" if len(apks) > 1 else "install", "-r", "-d"] + apks
        code, out = adb(*args, serial=s, timeout=300)
        say(code == 0 and "Success" in out, "Installed " + ", ".join(os.path.basename(x) for x in apks) if "Success" in out else (out.splitlines()[-1] if out else "Install failed"))
    if cmd == "shot" and len(a) == 1:
        d = os.path.join(HOME, "Pictures", "Screenshots")
        os.makedirs(d, exist_ok=True)
        path = os.path.join(d, time.strftime("android-%Y-%m-%d-%H%M%S.png"))
        with open(path, "wb") as f:
            r = subprocess.run([ADB, "-s", a[0], "exec-out", "screencap", "-p"], stdout=f, stderr=subprocess.PIPE, timeout=20)
        if r.returncode or os.path.getsize(path) == 0:
            os.remove(path)
            say(False, "Couldn't take the screenshot")
        if shutil.which("wl-copy"):
            with open(path, "rb") as f:
                subprocess.run(["wl-copy", "--type", "image/png"], stdin=f)
        say(True, "Saved and copied", path=path)
    if cmd == "qr":
        import secrets
        if not shutil.which("qrencode"):
            say(False, "qrencode isn't installed")
        name = "nullroot-" + secrets.token_hex(3)
        pw = secrets.token_urlsafe(8).replace("-", "x").replace("_", "y")
        d = os.path.join(HOME, ".cache", "nullroot")
        os.makedirs(d, exist_ok=True)
        png = os.path.join(d, "adb-pair-qr.png")
        code, out = run(["qrencode", "-o", png, "-s", "10", "-m", "2", f"WIFI:T:ADB;S:{name};P:{pw};;"])
        say(code == 0, out or "QR ready", name=name, password=pw, png=png)
    if cmd == "qrwait" and len(a) == 2:
        name, pw = a
        deadline = time.time() + 120
        while time.time() < deadline:
            hit = next((h for n, svc, h in mdns() if n == name and "pairing" in svc), None)
            if hit:
                code, out = adb("pair", hit, pw, timeout=20)
                if code or "Successfully" not in out:
                    say(False, out.splitlines()[-1] if out else "Pairing failed")
                ip = hit.rsplit(":", 1)[0]
                # the phone now offers a connect service on the same address
                for _ in range(15):
                    conn = next((h for n, svc, h in mdns() if "connect" in svc and h.rsplit(":", 1)[0] == ip), None)
                    if conn:
                        c2, o2 = adb("connect", conn, timeout=15)
                        if c2 == 0 and "connected" in o2 and "cannot" not in o2:
                            say(True, "Paired and connected over Wi-Fi")
                    if any(d["state"] == "device" and d["serial"].split(":")[0] == ip for d in devices()):
                        say(True, "Paired and connected over Wi-Fi")
                    time.sleep(1)
                say(True, "Paired. If it doesn't show up, connect with the IP:port on the Wireless debugging screen.")
            time.sleep(1)
        say(False, "No phone scanned the code in 2 minutes")
    if cmd == "emulator" and len(a) == 1:
        if not EMU:
            say(False, "The Android emulator isn't installed (Android Studio → SDK Manager)")
        subprocess.Popen([EMU, "-avd", a[0]], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
        say(True, "Starting " + a[0])
    sys.exit(__doc__)


if __name__ == "__main__":
    main()
