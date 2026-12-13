#!/usr/bin/env python3
"""Condense a Claude Code transcript (JSONL) into plain text for reflection."""
import json, re, sys

MAX = 80_000
SR = re.compile(r"<system-reminder>.*?</system-reminder>", re.S)

def clip(s, n):
    s = s.strip()
    return s if len(s) <= n else s[:n] + " …[cut]"

out, prompts = [], 0
for line in open(sys.argv[1], encoding="utf-8", errors="replace"):
    try:
        d = json.loads(line)
    except ValueError:
        continue
    t = d.get("type")
    if t not in ("user", "assistant") or d.get("isSidechain"):
        continue
    content = d.get("message", {}).get("content")
    if isinstance(content, str):
        content = [{"type": "text", "text": content}]
    for b in content or []:
        k = b.get("type")
        if t == "user" and k == "text":
            txt = SR.sub("", b.get("text", "")).strip()
            if txt and not txt.startswith("<local-command") and not txt.startswith("<command-"):
                prompts += 1
                out.append("USER: " + clip(txt, 2000))
        elif t == "user" and k == "tool_result":
            c = b.get("content")
            if isinstance(c, list):
                c = " ".join(x.get("text", "") for x in c if isinstance(x, dict))
            c = str(c or "")
            if b.get("is_error") or "rejected" in c[:300]:
                out.append("TOOL ERROR/REJECTED: " + clip(c, 500))
        elif t == "assistant" and k == "text":
            out.append("CLAUDE: " + clip(b.get("text", ""), 1500))
        elif t == "assistant" and k == "tool_use":
            out.append(f"CLAUDE used {b.get('name')}: " + clip(json.dumps(b.get('input', {}))[:300], 300))

text = "\n".join(out)
if len(text) > MAX:
    text = text[:20_000] + "\n…[middle of session omitted]…\n" + text[-(MAX - 20_000):]
print(f"#PROMPTS={prompts}")
print(text)
