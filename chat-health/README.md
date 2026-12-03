# Chat Health for Claude Code

Two gentle nudges that keep long Claude Code chats from quietly getting expensive and muddled.

## Why

Every time you send a message, Claude re-reads the whole chat so far. A fresh chat might re-read
50 to 80 thousand tokens per message. A chat that has run all afternoon, full of screenshots and
file listings, can re-read 500 thousand or more every single turn. It costs several times as much
per message, uses up your plan's allowance faster, and Claude's attention is spread across hours
of old material. Nobody notices, because nothing tells you.

People also wander. A chat that began on one project drifts into another, and the old
subject keeps riding along on every turn.

## What it does

1. **Heavy-chat warning.** When a chat's history passes about 350k tokens, Claude opens its next
   reply with one line saying the chat has grown heavy and offering to write a summary to start
   fresh. It speaks again only if the chat passes about 700k. Two nudges per chat at most, ever.
2. **New-subject check.** When your new message is about something unrelated to the chat so far,
   Claude offers once to move it to its own chat. Follow-ups and tangents of the same work are
   left alone. Claude makes that call, not a keyword list.

Nothing leaves your computer. The plugin only reads the chat log Claude Code already keeps on your Mac.

## Install

**Easiest:** paste this into Claude Code and press Return:

```
Install the chat-health plugin from https://github.com/Curioustorian/tools for me
```

**Or type these two lines yourself**, one at a time:

```
/plugin marketplace add Curioustorian/tools
/plugin install chat-health@curioustorian
```

Then restart Claude Code. It needs Python 3, which Macs with Apple's Command Line Tools already have.

## Settings (optional)

Create `~/.claude/chat-health.json` to change the defaults:

```json
{"warn_at": 350000, "warn_again_at": 700000, "split_check": "always", "gap_hours": 2}
```

1. `warn_at` and `warn_again_at`: the two warning levels, in tokens. Lower them to be warned sooner.
2. `split_check`: `"always"` checks every message, `"after_gap"` checks only after a pause of
   `gap_hours` or in a heavy chat, `"off"` turns the new-subject check off.

## Remove

```
/plugin uninstall chat-health@curioustorian
```

---

Free to use, change and share (MIT License).
If it saved you a headache, [buy me a cup of tea](https://ko-fi.com/curioustorian).
