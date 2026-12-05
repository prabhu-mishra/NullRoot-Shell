#!/usr/bin/env python3
"""Internet speed test for NullRoot (Cloudflare's speed test servers).

Prints one JSON object per line while it runs, so the dials can move live:
  {"phase": "ping", "ping": 12.3, "jitter": 1.1}
  {"phase": "download", "mbps": 87.2, "progress": 0.4}
  {"phase": "upload", "mbps": 20.1, "progress": 0.7}
  {"phase": "done", "download": .., "upload": .., "ping": .., "jitter": .., "server": "DEL"}
The last results are kept in ~/.local/state/nullroot/speedtest.json.
Your IP address is never printed or saved.
"""
import http.client
import json
import os
import socket
import ssl
import statistics
import sys
import threading
import time

HOST = "speed.cloudflare.com"
STREAMS = 4
SECONDS = 8          # per direction
WARMUP = 1.0         # ignored at the start (TCP ramp-up)
CHUNK = 64 * 1024
HISTORY = os.path.join(os.environ.get("XDG_STATE_HOME", os.path.expanduser("~/.local/state")), "nullroot", "speedtest.json")
CTX = ssl.create_default_context()


def emit(**kw):
    print(json.dumps(kw), flush=True)


ADDR = None   # the address that answered fastest (IPv6 can hang on some networks)


def pick_address():
    """Race every address of the server; keep the first that connects."""
    global ADDR
    infos = socket.getaddrinfo(HOST, 443, type=socket.SOCK_STREAM)
    winner, lock = [], threading.Lock()

    def attempt(info):
        try:
            sk = socket.socket(info[0], socket.SOCK_STREAM)
            sk.settimeout(3)
            sk.connect(info[4])
            sk.close()
            with lock:
                winner.append(info)
        except OSError:
            pass
    ts = [threading.Thread(target=attempt, args=(i,), daemon=True) for i in infos]
    for t in ts:
        t.start()
    deadline = time.time() + 3.5
    while not winner and time.time() < deadline and any(t.is_alive() for t in ts):
        time.sleep(0.02)
    if not winner:
        raise OSError("no route to " + HOST)
    ADDR = winner[0]


class Conn(http.client.HTTPSConnection):
    def connect(self):
        sk = socket.socket(ADDR[0], socket.SOCK_STREAM)
        sk.settimeout(self.timeout)
        sk.connect(ADDR[4])
        self.sock = CTX.wrap_socket(sk, server_hostname=HOST)


def conn():
    return Conn(HOST, timeout=10, context=CTX)


def ping():
    c = conn()
    times, server, city = [], "", ""
    for _ in range(12):
        t = time.perf_counter()
        c.request("GET", "/__down?bytes=0")
        r = c.getresponse()
        r.read()
        times.append((time.perf_counter() - t) * 1000)
        ray = r.getheader("cf-ray") or ""          # "…-DEL": the city code of the server
        server = r.getheader("cf-meta-colo") or (ray.rsplit("-", 1)[-1] if "-" in ray else server)
        city = r.getheader("cf-meta-city") or city
    c.close()
    times = sorted(times)[:-2] if len(times) > 4 else times      # drop outliers
    jitter = statistics.mean(abs(a - b) for a, b in zip(times, times[1:])) if len(times) > 1 else 0
    return min(times), jitter, server, city


class Meter:
    """Counts bytes from several threads; speed over the measured part."""
    def __init__(self):
        self.lock = threading.Lock()
        self.bytes = 0
        self.start = time.perf_counter()
        self.stop = False
        self.samples = []          # (t, bytes)

    def add(self, n):
        with self.lock:
            self.bytes += n

    def mbps(self, window=1.5):
        now = time.perf_counter()
        with self.lock:
            self.samples.append((now, self.bytes))
        old = [s for s in self.samples if s[0] <= now - window]
        base = old[-1] if old else self.samples[0]
        dt = now - base[0]
        return (self.bytes - base[1]) * 8 / dt / 1e6 if dt > 0.05 else 0


def download_worker(m):
    c = conn()
    while not m.stop:
        try:
            c.request("GET", "/__down?bytes=50000000")
            r = c.getresponse()
            while not m.stop:
                b = r.read(CHUNK)
                if not b:
                    break
                m.add(len(b))
        except (OSError, http.client.HTTPException):
            c.close()
            c = conn()
    c.close()


def upload_worker(m):
    data = os.urandom(CHUNK)
    size = 20_000_000
    while not m.stop:
        c = conn()
        try:
            c.putrequest("POST", "/__up")
            c.putheader("Content-Type", "application/octet-stream")
            c.putheader("Content-Length", str(size))
            c.endheaders()
            sent = 0
            while sent < size and not m.stop:
                n = min(CHUNK, size - sent)
                c.send(data[:n])
                sent += n
                m.add(n)
            if not m.stop:
                c.getresponse().read()
        except (OSError, http.client.HTTPException):
            pass
        finally:
            c.close()


def measure(phase, worker):
    m = Meter()
    threads = [threading.Thread(target=worker, args=(m,), daemon=True) for _ in range(STREAMS)]
    for t in threads:
        t.start()
    warm_bytes, warm_t = None, None
    while True:
        time.sleep(0.25)
        el = time.perf_counter() - m.start
        if warm_bytes is None and el >= WARMUP:
            warm_bytes, warm_t = m.bytes, time.perf_counter()
        emit(phase=phase, mbps=round(m.mbps(), 2), progress=round(min(1, el / SECONDS), 3))
        if el >= SECONDS:
            break
    m.stop = True
    total = (m.bytes - (warm_bytes or 0)) * 8 / (time.perf_counter() - (warm_t or m.start)) / 1e6
    return round(total, 2)


def main():
    try:
        pick_address()
        p, j, server, city = ping()
    except OSError as e:
        emit(phase="error", message="Can't reach the test server (" + type(e).__name__ + "). Are you online?")
        return 1
    emit(phase="ping", ping=round(p, 1), jitter=round(j, 1), server=server, city=city)
    down = measure("download", download_worker)
    emit(phase="download", mbps=down, progress=1)
    up = measure("upload", upload_worker)
    result = {"download": down, "upload": up, "ping": round(p, 1), "jitter": round(j, 1),
              "server": server, "city": city, "at": time.time()}
    try:
        with open(HISTORY) as f:
            hist = json.load(f)
    except (OSError, ValueError):
        hist = []
    hist = (hist + [result])[-10:]
    os.makedirs(os.path.dirname(HISTORY), exist_ok=True)
    with open(HISTORY, "w") as f:
        json.dump(hist, f)
    emit(phase="done", **result)
    return 0


if __name__ == "__main__":
    sys.exit(main())
