#!/usr/bin/env python3
"""NullRoot hardware check: what this computer has and whether it's set up
right. Prints a JSON list of {id, title, detail, ok (true/false/null), fix}.
'fix' is a shell command to run in a terminal, when there is one."""
import glob
import json
import os
import re
import shutil
import subprocess


def run(*a):
    try:
        return subprocess.run(a, capture_output=True, text=True, timeout=8).stdout
    except Exception:
        return ""


def read(p, d=""):
    try:
        return open(p).read().strip()
    except OSError:
        return d


def pkg(name):
    return subprocess.run(["pacman", "-Q", name], capture_output=True).returncode == 0


out = []


def add(i, title, detail, ok=None, fix=""):
    out.append({"id": i, "title": title, "detail": detail, "ok": ok, "fix": fix})


# CPU + microcode
cpu = re.search(r"model name\s*:\s*(.+)", read("/proc/cpuinfo"))
cpu = cpu.group(1).strip() if cpu else "Unknown"
vendor = "intel" if "Intel" in cpu else "amd" if "AMD" in cpu else ""
threads = os.cpu_count()
uc = pkg(vendor + "-ucode") if vendor else None
add("cpu", cpu, f"{threads} threads" + ("" if uc is None else " · microcode " + ("installed" if uc else "missing: security and stability fixes for your CPU")),
    uc, "" if uc or not vendor else f"sudo pacman -S {vendor}-ucode")

# GPUs and their drivers
gpus = [l.split(": ", 1)[1] for l in run("lspci").splitlines() if re.search(r"VGA|3D controller|Display controller", l)]
mods = read("/proc/modules")
for g in gpus:
    short = re.sub(r"\s*\(rev .*\)$", "", g)
    short = re.sub(r"^(NVIDIA Corporation|Intel Corporation|Advanced Micro Devices, Inc\. \[AMD/ATI\])\s*", "", short)
    if "NVIDIA" in g:
        loaded = re.search(r"^nvidia ", mods, re.M) is not None
        smi = run("nvidia-smi", "--query-gpu=driver_version", "--format=csv,noheader").strip()
        modeset = read("/sys/module/nvidia_drm/parameters/modeset") == "Y"
        ok = loaded and modeset
        detail = (f"driver {smi}" if smi else "driver loaded" if loaded else "the NVIDIA driver isn't loaded") + \
                 ("" if not loaded else " · modesetting " + ("on" if modeset else "off: Wayland needs it"))
        add("gpu-nvidia", "NVIDIA " + short, detail, ok, "" if loaded else "sudo pacman -S nvidia-open-dkms nvidia-utils")
    elif "Intel" in g:
        ok = re.search(r"^(i915|xe) ", mods, re.M) is not None
        va = pkg("intel-media-driver")
        add("gpu-intel", "Intel " + short, ("driver loaded" if ok else "no driver loaded") + " · video decoding " + ("on" if va else "off (smooth video in browsers needs it)"),
            ok and va, "" if va else "sudo pacman -S intel-media-driver")
    elif "AMD" in g or "ATI" in g:
        ok = re.search(r"^amdgpu ", mods, re.M) is not None
        add("gpu-amd", "AMD " + short, "driver loaded" if ok else "amdgpu isn't loaded", ok)

# memory
mem = dict(re.findall(r"^(\w+):\s+(\d+)", read("/proc/meminfo"), re.M))
gb = int(mem.get("MemTotal", 0)) / 1048576
swap = int(mem.get("SwapTotal", 0)) / 1048576
zram = bool(glob.glob("/sys/block/zram*"))
add("ram", f"{gb:.1f} GB memory", (f"{swap:.1f} GB swap" + (" (zram)" if zram else "")) if swap else "no swap: big apps can freeze the system when memory runs out",
    swap > 0, "" if swap else "sudo pacman -S zram-generator && echo -e '[zram0]\\nzram-size = ram / 2' | sudo tee /etc/systemd/zram-generator.conf && sudo systemctl daemon-reload && sudo systemctl start systemd-zram-setup@zram0")

# disk space and health
st = os.statvfs("/")
free = st.f_bavail * st.f_frsize / 1e9
total = st.f_blocks * st.f_frsize / 1e9
src = run("findmnt", "-no", "SOURCE", "/").strip()
dev = re.sub(r"\[.*\]$", "", src)
parent = run("lsblk", "-no", "PKNAME", dev).strip().splitlines()
disk = "/dev/" + parent[0] if parent and parent[0] else dev
model = read(f"/sys/block/{os.path.basename(disk)}/device/model")
add("disk", (model or os.path.basename(disk)) + f" · {total:.0f} GB", f"{free:.0f} GB free ({free / total * 100:.0f}%)" if total else "", free / max(total, 1) > 0.1)
nvme_warn = read(f"/sys/block/{os.path.basename(disk)}/device/critical_warning") if "nvme" in disk else ""
smart = run("smartctl", "-H", disk) if shutil.which("smartctl") else ""
if "PASSED" in smart or "OK" in smart:
    add("disk-health", "Drive health", "the drive reports no problems", True)
elif "FAILED" in smart:
    add("disk-health", "Drive health", "the drive reports it is failing: back up now", False)
elif nvme_warn not in ("", "0", "0x00"):
    add("disk-health", "Drive health", "the drive reports a warning: back up soon", False)

# battery
for b in glob.glob("/sys/class/power_supply/BAT*"):
    full = int(read(b + "/energy_full", read(b + "/charge_full", "0")) or 0)
    design = int(read(b + "/energy_full_design", read(b + "/charge_full_design", "0")) or 0)
    cyc = read(b + "/cycle_count")
    if design:
        h = full / design * 100
        add("battery", "Battery", f"{h:.0f}% of its original capacity" + (f" · {cyc} charge cycles" if cyc and cyc != "0" else ""), h >= 70)

# temperature
t = run("sensors", "-j") if shutil.which("sensors") else ""
try:
    hot = 0
    for chip, v in json.loads(t or "{}").items():
        if not any(k in chip for k in ("coretemp", "k10temp", "zenpower", "acpitz")):
            continue
        for feat in v.values():
            if isinstance(feat, dict):
                for k, val in feat.items():
                    if k.endswith("_input") and isinstance(val, (int, float)):
                        hot = max(hot, val)
    if hot:
        add("temp", "CPU temperature", f"{hot:.0f}°C now" + (": running hot, check the fans and vents" if hot > 90 else ""), hot <= 90)
except ValueError:
    pass

# wireless and audio
wifi = [os.path.basename(os.path.dirname(p)) for p in glob.glob("/sys/class/net/*/wireless")]
add("wifi", "Wi-Fi", ("adapter " + ", ".join(wifi)) if wifi else "no Wi-Fi adapter found", bool(wifi) or None)
bt = glob.glob("/sys/class/bluetooth/hci*")
bts = run("systemctl", "is-active", "bluetooth").strip()
if bt:
    add("bluetooth", "Bluetooth", "on" if bts == "active" else "the bluetooth service is off", bts == "active",
        "" if bts == "active" else "sudo systemctl enable --now bluetooth")
pw = run("systemctl", "--user", "is-active", "pipewire").strip() == "active"
wp = run("systemctl", "--user", "is-active", "wireplumber").strip() == "active"
add("audio", "Sound", "PipeWire is running" if pw and wp else "PipeWire or WirePlumber isn't running", pw and wp,
    "" if pw and wp else "systemctl --user enable --now pipewire pipewire-pulse wireplumber")

# firmware updates
if shutil.which("fwupdmgr"):
    up = run("fwupdmgr", "get-updates", "--json")
    try:
        n = sum(len(d.get("Releases", [])) for d in json.loads(up or "{}").get("Devices", []))
        add("firmware", "Firmware", f"{n} update(s) for your devices" if n else "up to date", n == 0, "fwupdmgr update" if n else "")
    except ValueError:
        add("firmware", "Firmware", "couldn't check", None)
else:
    add("firmware", "Firmware updates", "fwupd isn't installed (BIOS, SSD and dock updates from Linux)", None, "sudo pacman -S fwupd && fwupdmgr refresh && fwupdmgr get-updates")

# software versions
kern = os.uname().release
hypr = re.search(r"Hyprland ([\d.]+)", run("hyprctl", "version"))
add("software", "Linux " + kern, "Hyprland " + (hypr.group(1) if hypr else "?"), None)

print(json.dumps(out))
