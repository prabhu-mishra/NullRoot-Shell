#!/usr/bin/env python3
"""NullRoot-Shell: what's listening on which port (Control centre → Ports).

  ports.py list            JSON: your listening ports, dev servers first
  ports.py stop <pid>      ask it to stop (SIGTERM)
  ports.py kill <pid>      make it stop (SIGKILL)
  ports.py free <port>     stop whatever of yours listens on that port
  ports.py qr <url>        a QR code for it (needs qrencode): png path

Only your own processes: you can see and stop them without sudo. Everything
prints one line of JSON.
"""
import json
import os
import re
import shutil
import signal
import subprocess
import sys
import time

HOME = os.path.expanduser("~")
UID = os.getuid()
# what looks like something you're building, by its command line
DEV = re.compile(r"\b(node|bun|deno|npm|pnpm|yarn|npx|vite|next|nuxt|astro|webpack|esbuild|parcel|"
                 r"python[0-9.]*|uvicorn|gunicorn|flask|django|manage\.py|http\.server|jupyter|"
                 r"ruby|rails|puma|php|artisan|java|gradle|mvn|spring|go|air|cargo|trunk|dotnet|"
                 r"hugo|jekyll|zola|mkdocs|live-server|caddy|nginx|redis-server|postgres|mysqld|mongod|"
                 r"docker-proxy|beam\.smp|elixir|mix|flutter|dart|expo|metro|ng|svelte-kit|remix|"
                 r"wrangler|firebase|supabase|ollama|code-server|storybook|json-server|hardhat|anvil)\b")
DB = {"postgres": "PostgreSQL", "mysqld": "MySQL", "redis-server": "Redis", "mongod": "MongoDB", "ollama": "Ollama"}


def say(ok, msg, **extra):
    print(json.dumps({"ok": ok, "msg": msg, **extra}))
    sys.exit(0 if ok else 1)


def lan_ip():
    try:
        out = subprocess.run(["ip", "-4", "route", "get", "1.1.1.1"], capture_output=True, text=True, timeout=3).stdout
        m = re.search(r"\bsrc (\d+\.\d+\.\d+\.\d+)", out)
        return m.group(1) if m else ""
    except (OSError, subprocess.TimeoutExpired):
        return ""


def mine(pid):
    try:
        return os.stat(f"/proc/{pid}").st_uid == UID
    except OSError:
        return False


def info(pid):
    def read(p):
        try:
            with open(p, "rb") as f:
                return f.read()
        except OSError:
            return b""
    cmd = [a.decode(errors="replace") for a in read(f"/proc/{pid}/cmdline").split(b"\0") if a]
    try:
        cwd = os.readlink(f"/proc/{pid}/cwd")
    except OSError:
        cwd = ""
    try:
        with open(f"/proc/{pid}/stat") as f:
            start = int(f.read().rsplit(")", 1)[1].split()[19])
        with open("/proc/uptime") as f:
            up = float(f.read().split()[0])
        age = int(up - start / os.sysconf("SC_CLK_TCK"))
    except (OSError, ValueError, IndexError):
        age = -1
    return cmd, cwd, age


def short(cmd):
    """node /home/me/app/node_modules/.bin/vite --port 5173 → vite --port 5173"""
    if not cmd:
        return ""
    parts = []
    for a in cmd[:6]:
        if "/" in a and not a.startswith("-"):
            a = os.path.basename(a.rstrip("/"))
        parts.append(a)
    s = " ".join(parts)
    s = re.sub(r"^(node|python[0-9.]*|bun|deno) (?=[^-])", "", s) if len(parts) > 1 else s
    return s[:90]


def listening():
    try:
        out = subprocess.run(["ss", "-ltnpH"], capture_output=True, text=True, timeout=5).stdout
    except (OSError, subprocess.TimeoutExpired):
        return []
    seen, res = set(), []
    ip = lan_ip()
    for line in out.splitlines():
        f = line.split()
        if len(f) < 5:
            continue
        local = f[3]
        host, _, port = local.rpartition(":")
        host = host.strip("[]").split("%")[0]
        users = re.findall(r'\("([^"]+)",pid=(\d+)', line)
        if not users:
            continue                                  # not yours (or the system's)
        name, pid = users[0][0], int(users[0][1])
        if not mine(pid):
            continue
        key = (pid, port)
        everywhere = host in ("0.0.0.0", "*", "::", "")
        if key in seen:
            # the same server on IPv4 and IPv6: remember if either is open to the network
            for r in res:
                if r["pid"] == pid and r["port"] == int(port):
                    r["lan"] = r["lan"] or everywhere
            continue
        seen.add(key)
        cmd, cwd, age = info(pid)
        line_cmd = " ".join(cmd)
        dev = bool(DEV.search(line_cmd)) and "kdeconnect" not in line_cmd
        project = os.path.basename(cwd) if cwd and cwd != HOME and cwd != "/" else ""
        label = DB.get(name) or project or name
        res.append({"port": int(port), "pid": pid, "name": name, "label": label, "project": project,
                    "cwd": cwd, "cmd": short(cmd), "age": age, "dev": dev, "lan": everywhere,
                    "local": host in ("127.0.0.1", "::1", "localhost") or host.startswith("127.")})
    for r in res:
        r["url"] = f"http://localhost:{r['port']}"
        r["lanUrl"] = f"http://{ip}:{r['port']}" if r["lan"] and ip else ""
    res.sort(key=lambda r: (not r["dev"], r["port"]))
    return res


def stop(pid, sig):
    if not mine(pid):
        say(False, "That isn't one of yours")
    try:
        os.kill(pid, sig)
    except ProcessLookupError:
        say(True, "It had already stopped")
    except PermissionError:
        say(False, "Not allowed to stop it")
    for _ in range(20):
        time.sleep(0.1)
        if not os.path.exists(f"/proc/{pid}"):
            say(True, "Stopped")
    say(sig == signal.SIGKILL, "Asked it to stop; it's still running (Force stop ends it)" if sig != signal.SIGKILL else "Stopped")


def main():
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    cmd, a = sys.argv[1], sys.argv[2:]
    if cmd == "list":
        print(json.dumps({"ports": listening(), "ip": lan_ip(), "qr": bool(shutil.which("qrencode"))}))
        return
    if cmd in ("stop", "kill") and len(a) == 1 and a[0].isdigit():
        stop(int(a[0]), signal.SIGTERM if cmd == "stop" else signal.SIGKILL)
    if cmd == "free" and len(a) == 1 and a[0].isdigit():
        hits = [p for p in listening() if p["port"] == int(a[0])]
        if not hits:
            say(True, f"Nothing of yours is on port {a[0]}")
        stop(hits[0]["pid"], signal.SIGTERM)
    if cmd == "qr" and len(a) == 1:
        if not shutil.which("qrencode"):
            say(False, "Install qrencode for a QR code")
        d = os.path.join(HOME, ".cache", "nullroot")
        os.makedirs(d, exist_ok=True)
        png = os.path.join(d, "port-qr.png")
        r = subprocess.run(["qrencode", "-o", png, "-s", "8", "-m", "2", a[0]], capture_output=True)
        say(r.returncode == 0, "", png=png)
    sys.exit(__doc__)


if __name__ == "__main__":
    main()
