# Typing Guard

Stop your palm from moving the cursor while you type.

On a Mac laptop, the heel of your hand can brush the trackpad mid-sentence. The trackpad reads it
as a click, your cursor jumps, and your next words land in the wrong place. macOS has no setting to
ignore the trackpad while you type. Typing Guard adds one.

## What it does

1. When you type a key, Typing Guard ignores trackpad and mouse clicks for the next 0.6 seconds.
2. Keyboard shortcuts (anything with Command or Control held) don't count as typing.
3. A click with Shift, Command, Option or Control held always goes through, because that's on purpose.
4. Everything else works normally. Moving the pointer and scrolling are never blocked.

It's one small file of Swift code, about 90 lines, that you can read for yourself. It has no
menu-bar icon, no settings window and no network access, and it collects nothing. It keeps a
short log on your Mac of the clicks it ignored.

## Install

**Easiest:** open the **Terminal** app (it's in Applications > Utilities), paste this line, and press Return:

```
curl -fsSL https://curioustorian.github.io/tools/install-typing-guard.sh | bash
```

It downloads the source, builds Typing Guard on your Mac, and sets it to start when you log in.

**If you use Claude**, you can instead say: *"Install Typing Guard from https://github.com/Curioustorian/tools for me."*

Then, one time only:

1. If your Mac doesn't have Apple's free Command Line Tools yet, an Apple window offers to install
   them. Click **Install**, wait for it to finish, then run the line above again.
2. System Settings opens to **Privacy & Security**. Open the **Accessibility** list (on macOS 27
   and later it's called **Device Control and Data Access**). If Typing Guard is there, turn it on.
   If it isn't, click **+** under the list, pick **Typing Guard** from Applications, and turn it on.
   This permission is what lets it see a click before your apps do.

That's it. It starts by itself every time you log in.

**Why build it on your own Mac?** Apps from the internet need a paid Apple signature to open without
warnings. Building it yourself from the readable source skips that, and you can see exactly what you're running.

## Adjust the timing

0.6 seconds suits most people. If it ignores a click you meant, make it shorter. If your palm still
gets through, make it longer. Paste these two lines into Terminal (here 0.4 seconds):

```
defaults write local.typingguard GuardWindow -float 0.4
launchctl kickstart -k gui/$(id -u)/local.typingguard
```

## See what it caught

```
open ~/Library/Logs/typing-guard.log
```

## Update or uninstall

1. **Update:** run the same install line again. If clicks stop being
   filtered afterward, turn Typing Guard off and on again in that same list.
2. **Uninstall:** paste this into Terminal:
   `curl -fsSL https://github.com/Curioustorian/tools/raw/main/typing-guard/Uninstall%20Typing%20Guard.command | bash`

## Requirements

A Mac running macOS 13 or later, on Apple silicon or Intel.

---

Free to use, change and share (MIT License).
If it saved you a headache, [buy me a cup of tea](https://ko-fi.com/curioustorian).
