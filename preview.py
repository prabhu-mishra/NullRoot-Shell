#!/usr/bin/env python3
"""Look at the site while it changes:  python3 preview.py  →  http://localhost:4173
The page reloads by itself when a file is saved. Only for your computer; the hosted site doesn't need it."""
import http.server, os, time
ROOT = os.path.dirname(os.path.abspath(__file__))
def stamp():
    return max((os.stat(os.path.join(d, f)).st_mtime_ns for d, dirs, fs in os.walk(ROOT) if ".git" not in d for f in fs), default=0)
JS = b"<script>(async()=>{let v;for(;;){try{const t=await(await fetch('/__v')).text();if(v&&t!==v)location.reload();v=t}catch(e){}await new Promise(r=>setTimeout(r,700))}})()</script>"
class H(http.server.SimpleHTTPRequestHandler):
    def __init__(s, *a): super().__init__(*a, directory=ROOT)
    def log_message(s, *a): pass
    def end_headers(s): s.send_header("Cache-Control", "no-store"); super().end_headers()
    def send(s, body, kind):
        s.send_response(200); s.send_header("Content-Type", kind); s.send_header("Content-Length", str(len(body))); s.end_headers(); s.wfile.write(body)
    def do_GET(s):
        p = s.path.split("?")[0]
        if p == "/__v": return s.send(str(stamp()).encode(), "text/plain")
        if p in ("/", "/index.html"):
            return s.send(open(os.path.join(ROOT, "index.html"), "rb").read() + JS, "text/html; charset=utf-8")
        super().do_GET()
http.server.ThreadingHTTPServer(("127.0.0.1", 4173), H).serve_forever()
