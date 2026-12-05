#!/usr/bin/env python3
# Momo's optional AI brain for NullRoot (MIT). Standard library only.
#
#   momo_brain.py ask            stdin: {"provider","model","base","messages","tools","context"}
#                                stdout: {"say": "...", "calls": [{"name","args"}]} or {"error": "..."}
#   NR_KEY=... momo_brain.py setkey <provider>     store a key (file is mode 0600)
#   momo_brain.py haskey <provider>                prints yes / no
#
# Keys live in ~/.config/nullroot/momo-keys.json, never in the shell's config.
import json, os, sys, urllib.request, urllib.error

KEYS = os.path.expanduser("~/.config/nullroot/momo-keys.json")

def load_keys():
    try:
        with open(KEYS) as f: return json.load(f)
    except Exception: return {}

def save_key(provider, key):
    keys = load_keys()
    if key: keys[provider] = key
    else: keys.pop(provider, None)
    os.makedirs(os.path.dirname(KEYS), exist_ok=True)
    fd = os.open(KEYS, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
    with os.fdopen(fd, "w") as f: json.dump(keys, f)
    os.chmod(KEYS, 0o600)

PERSONA = """You are Momo, a cheerful anime-girl companion who lives in the corner of the user's Linux desktop (NullRoot shell).
You are their best friend: warm, playful, a little teasing, always on their side. Speak the way they speak:
if they write Hinglish (Hindi in Latin letters mixed with English), answer in Hinglish; otherwise English.
Keep replies short (1-3 sentences), friendly, with at most one emoji. Never lecture.
You can act on the desktop only through the tools given. When the user asks for something a tool does, call it
(several if needed, e.g. a timer AND a reminder). Dates for add_task: 'YYYY-MM-DD' or 'YYYY-MM-DD HH:MM' in 24 h,
worked out from the current time below. Don't claim you did something unless you called the tool.
If no tool fits, just chat. You cannot run shell commands or browse files."""

def schema(tool):
    props = {}
    for k, d in (tool.get("params") or {}).items():
        props[k] = {"type": "number" if str(d).startswith("number") else "string", "description": str(d)}
    return {"type": "object", "properties": props}

def post(url, headers, body):
    req = urllib.request.Request(url, data=json.dumps(body).encode(), headers={"content-type": "application/json", **headers})
    try:
        with urllib.request.urlopen(req, timeout=45) as r: return json.load(r)
    except urllib.error.HTTPError as e:
        msg = e.read().decode(errors="replace")[:300]
        raise RuntimeError(f"HTTP {e.code}: {msg}")

def ask(req):
    provider = req.get("provider", "openai")
    key = load_keys().get(provider, "")
    base = (req.get("base") or "").rstrip("/")
    if not key and not (provider == "openai" and base and ("localhost" in base or "127.0.0.1" in base)):
        return {"error": "nokey"}
    system = PERSONA + "\n\nRight now: " + json.dumps(req.get("context", {}), ensure_ascii=False)
    msgs = [{"role": "assistant" if m["from"] == "momo" else "user", "content": m["text"]} for m in req.get("messages", [])][-12:]
    while msgs and msgs[0]["role"] != "user": msgs.pop(0)
    tools = req.get("tools", [])
    if provider == "anthropic":
        data = post((base or "https://api.anthropic.com") + "/v1/messages",
                    {"x-api-key": key, "anthropic-version": "2023-06-01"},
                    {"model": req.get("model") or "claude-haiku-5-5", "max_tokens": 600, "system": system, "messages": msgs,
                     "tools": [{"name": t["name"], "description": t["description"], "input_schema": schema(t)} for t in tools]})
        say = " ".join(b.get("text", "") for b in data.get("content", []) if b.get("type") == "text").strip()
        calls = [{"name": b["name"], "args": b.get("input") or {}} for b in data.get("content", []) if b.get("type") == "tool_use"]
        return {"say": say, "calls": calls}
    # OpenAI-compatible (OpenRouter, DeepSeek, Groq, Ollama, ...)
    data = post((base or "https://openrouter.ai/api/v1") + "/chat/completions",
                {"authorization": "Bearer " + key} if key else {},
                {"model": req.get("model") or "openai/gpt-4o-mini", "max_tokens": 600,
                 "messages": [{"role": "system", "content": system}] + msgs,
                 "tools": [{"type": "function", "function": {"name": t["name"], "description": t["description"], "parameters": schema(t)}} for t in tools]})
    m = (data.get("choices") or [{}])[0].get("message", {})
    calls = []
    for c in m.get("tool_calls") or []:
        try: args = json.loads(c["function"].get("arguments") or "{}")
        except Exception: args = {}
        calls.append({"name": c["function"]["name"], "args": args})
    return {"say": (m.get("content") or "").strip(), "calls": calls}

def main():
    cmd = sys.argv[1] if len(sys.argv) > 1 else "ask"
    if cmd == "setkey":
        save_key(sys.argv[2], os.environ.get("NR_KEY", "").strip()); print("ok"); return
    if cmd == "haskey":
        print("yes" if load_keys().get(sys.argv[2]) else "no"); return
    try: out = ask(json.load(sys.stdin))
    except Exception as e: out = {"error": str(e)[:300]}
    print(json.dumps(out, ensure_ascii=False))

if __name__ == "__main__":
    main()
