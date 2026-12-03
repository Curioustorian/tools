#!/usr/bin/env python3
"""Chat Health for Claude Code.

Two gentle checks that run each time you send a message:

  weight  Warns (at most twice per chat) when the chat's history has grown so large that
          starting fresh would be cheaper and sharper. Every turn re-reads the whole history,
          so a long chat costs more per message and Claude's attention gets spread thinner.

  split   Asks Claude to notice when you've changed subject, and offer once to move the
          new subject to its own chat.

Settings (all optional) live in ~/.claude/chat-health.json, for example:
  {"warn_at": 350000, "warn_again_at": 700000, "split_check": "always", "gap_hours": 2}
split_check can be "always", "after_gap" (only after a long pause or in a heavy chat), or "off".
"""
import datetime
import json
import os
import sys

HOME = os.path.expanduser("~")
CONFIG = os.path.join(HOME, ".claude", "chat-health.json")
STATE_DIR = os.path.join(HOME, ".claude", "chat-health-state")
DEFAULTS = {"warn_at": 350_000, "warn_again_at": 700_000, "split_check": "always", "gap_hours": 2}


def settings():
    s = dict(DEFAULTS)
    try:
        with open(CONFIG) as f:
            s.update({k: v for k, v in json.load(f).items() if k in DEFAULTS})
    except Exception:
        pass
    return s


def context_size(usage):
    u = usage or {}
    return (u.get("cache_read_input_tokens") or 0) + (u.get("cache_creation_input_tokens") or 0) \
        + (u.get("input_tokens") or 0)


def is_typed_message(d):
    """True for a message the person typed (not a tool result or an injected note)."""
    if d.get("type") != "user":
        return False
    c = (d.get("message") or {}).get("content")
    if isinstance(c, list):
        if any(isinstance(x, dict) and x.get("type") == "tool_result" for x in c):
            return False
        c = " ".join(x.get("text", "") for x in c if isinstance(x, dict))
    c = (c or "").strip()
    return bool(c) and not c.startswith("<")


def read_transcript(path):
    """One pass: first and latest context size, typed-message count, time of last typed message."""
    first = latest = 0
    turns = 0
    last_ts = None
    with open(path, "rb") as f:
        for raw in f:
            if b'"usage"' not in raw and b'"type":"user"' not in raw:
                continue
            try:
                d = json.loads(raw)
            except Exception:
                continue
            u = (d.get("message") or {}).get("usage")
            if u:
                size = context_size(u)
                if size:
                    first = first or size
                    latest = size
            elif is_typed_message(d):
                turns += 1
                last_ts = d.get("timestamp") or last_ts
    return first, latest, turns, last_ts


def weight_check(sid, first, latest, turns, s):
    if latest < s["warn_at"]:
        return ""
    level = 2 if latest >= s["warn_again_at"] else 1
    os.makedirs(STATE_DIR, exist_ok=True)
    state = os.path.join(STATE_DIR, sid)
    try:
        if int(open(state).read().strip()) >= level:
            return ""
    except Exception:
        pass
    with open(state, "w") as f:
        f.write(str(level))
    multiple = f", about {latest / first:.0f} times what it cost at the start" if first and latest / first >= 2 else ""
    return f"""<chat-health-weight level="{level}">
This chat now carries about {latest / 1000:.0f}k tokens of history, re-read on every turn{multiple},
after {turns} messages.
INSTRUCTION TO CLAUDE: open your reply with ONE short plain line telling the user this chat has
grown heavy and that a fresh chat would be cheaper and sharper. Offer to write a short summary
they can paste into a new chat so it picks up where this one left off. Then answer normally.
Say it once; do not repeat it on later turns.
</chat-health-weight>"""


def split_check(latest, turns, last_ts, s):
    mode = s["split_check"]
    if mode == "off" or turns < 2:
        return ""
    gap_h = 0.0
    if last_ts:
        try:
            then = datetime.datetime.fromisoformat(last_ts.replace("Z", "+00:00"))
            gap_h = (datetime.datetime.now(datetime.timezone.utc) - then).total_seconds() / 3600
        except Exception:
            pass
    if gap_h >= s["gap_hours"]:
        why = f"{gap_h:.0f} hours since the last message, so a new subject is likely"
    elif latest >= s["warn_at"]:
        why = f"the chat is at {latest / 1000:.0f}k tokens"
    elif mode == "after_gap":
        return ""
    else:
        why = "routine check"
    return f"""<chat-health-topic reason="{why}">
INSTRUCTION TO CLAUDE: before answering, compare the user's new message with what this chat has
been about. If it is a genuinely new, unrelated subject (not a follow-up or tangent of the same
work), open your reply with exactly one line offering to move it to its own chat, and on yes
write a short self-contained summary they can paste to start it. If it is the same subject, say
nothing about this check.
</chat-health-topic>"""


def main():
    try:
        event = json.load(sys.stdin) or {}
    except Exception:
        return
    path = event.get("transcript_path") or ""
    if not path or not os.path.isfile(path):
        return
    sid = event.get("session_id") or os.path.splitext(os.path.basename(path))[0]
    s = settings()
    try:
        first, latest, turns, last_ts = read_transcript(path)
    except Exception:
        return
    notes = [n for n in (weight_check(sid, first, latest, turns, s),
                         split_check(latest, turns, last_ts, s)) if n]
    if notes:
        print("\n".join(notes))


if __name__ == "__main__":
    try:
        main()
    except Exception:
        pass  # a hook must never get in the way of the person typing
    sys.exit(0)
