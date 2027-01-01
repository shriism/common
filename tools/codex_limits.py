#!/usr/bin/env python3
"""Show how much of a Codex plan's limits are used. Spends nothing.

Usage: tools/codex_limits.py [config folder]   (default ~/.codex_secondary)
"""
import json, os, subprocess, sys, time

home = os.path.expanduser(sys.argv[1] if len(sys.argv) > 1 else "~/.codex_secondary")
server = subprocess.Popen(["codex", "app-server"], env={**os.environ, "CODEX_HOME": home}, text=True,
                          stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)

def send(**message):
    server.stdin.write(json.dumps(message) + "\n")
    server.stdin.flush()

def reply(number):
    for line in server.stdout:
        message = json.loads(line)
        if message.get("id") == number:
            if "error" in message: sys.exit(f"Codex: {message['error']}")
            return message["result"]
    sys.exit("Codex closed without answering.")

try:
    send(id=1, method="initialize", params={"clientInfo": {"name": "limits", "version": "1"}})
    reply(1)
    send(method="initialized")
    send(id=2, method="account/rateLimits/read")
    limits = reply(2)["rateLimits"]
finally:
    server.kill()

for key in ("primary", "secondary"):
    if window := limits.get(key):
        hours = window["windowDurationMins"] / 60
        reset = time.strftime("%a %b %d %H:%M", time.localtime(window["resetsAt"]))
        print(f"{hours:.0f}-hour limit: {window['usedPercent']}% used, resets {reset}")
print("Credits:", (limits.get("credits") or {}).get("balance"))
