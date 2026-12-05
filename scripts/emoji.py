#!/usr/bin/env python3
"""Every emoji with its name, as JSON: [["🔥", "fire"], …] (from Python's Unicode data)."""
import json
import unicodedata

RANGES = [(0x1F300, 0x1F5FF), (0x1F600, 0x1F64F), (0x1F680, 0x1F6FF), (0x1F900, 0x1F9FF),
          (0x1FA70, 0x1FAFF), (0x2600, 0x26FF), (0x2700, 0x27BF), (0x1F1E6, 0x1F1FF)]
out = []
for a, b in RANGES:
    for cp in range(a, b + 1):
        ch = chr(cp)
        name = unicodedata.name(ch, "")
        if name and unicodedata.category(ch) == "So":
            out.append([ch, name.lower()])
print(json.dumps(out, ensure_ascii=False))
