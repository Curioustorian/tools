// Typing Guard
// Ignores trackpad and mouse clicks that land within a short moment after you type a key,
// so a palm brushing the trackpad can't throw your cursor somewhere else mid-sentence.
//
// Rules:
//   1. Typing a key starts a short guard window (0.6 seconds unless you set another value).
//   2. Keyboard shortcuts (anything typed with Command or Control held) do NOT start the window.
//   3. A click with Shift, Command, Option or Control held always goes through; that is deliberate.
//   4. A click that lands inside the window is dropped, along with its drag and release.
//
// Change the window:  defaults write local.typingguard GuardWindow -float 0.4
// Then restart it:    launchctl kickstart -k gui/$(id -u)/local.typingguard
// Activity log:       ~/Library/Logs/typing-guard.log
//
// Free to use, change and share under the MIT License (see LICENSE).

import Cocoa
import ApplicationServices

let defaults = UserDefaults(suiteName: "local.typingguard")
let storedWindow = defaults?.double(forKey: "GuardWindow") ?? 0
let guardWindow: Double = (storedWindow > 0 && storedWindow <= 3) ? storedWindow : 0.6

let deliberateClick: CGEventFlags = [.maskShift, .maskCommand, .maskAlternate, .maskControl]
let shortcutKey: CGEventFlags = [.maskCommand, .maskControl]

var lastKey: Double = 0
var swallowing = Set<Int64>()          // mouse buttons whose press we dropped, so we drop the release too

let logURL = FileManager.default.homeDirectoryForCurrentUser
    .appendingPathComponent("Library/Logs/typing-guard.log")

func log(_ s: String) {
    let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd hh:mm:ss a"
    let line = "\(f.string(from: Date()))  \(s)\n"
    guard let data = line.data(using: .utf8) else { return }
    if let h = try? FileHandle(forWritingTo: logURL) { h.seekToEndOfFile(); h.write(data); h.closeFile() }
    else { try? data.write(to: logURL) }
}

var tapRef: CFMachPort?

let callback: CGEventTapCallBack = { _, type, event, _ in
    if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
        if let t = tapRef { CGEvent.tapEnable(tap: t, enable: true) }
        return Unmanaged.passUnretained(event)
    }
    let now = ProcessInfo.processInfo.systemUptime
    switch type {
    case .keyDown:
        if event.flags.intersection(shortcutKey).isEmpty { lastKey = now }
    case .leftMouseDown, .rightMouseDown, .otherMouseDown:
        let since = now - lastKey
        if since < guardWindow && event.flags.intersection(deliberateClick).isEmpty {
            swallowing.insert(event.getIntegerValueField(.mouseEventButtonNumber))
            log(String(format: "ignored a click %.2fs after typing", since))
            return nil
        }
    case .leftMouseUp, .rightMouseUp, .otherMouseUp:
        if swallowing.remove(event.getIntegerValueField(.mouseEventButtonNumber)) != nil { return nil }
    case .leftMouseDragged, .rightMouseDragged, .otherMouseDragged:
        if swallowing.contains(event.getIntegerValueField(.mouseEventButtonNumber)) { return nil }
    default: break
    }
    return Unmanaged.passUnretained(event)
}

// Ask for Accessibility permission. A running process may never notice the permission being
// granted, so instead of waiting here we quit; the login item starts a fresh copy a few seconds
// later, and that fresh copy sees the new permission.
let opts = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
if !AXIsProcessTrustedWithOptions(opts) {
    log("waiting for permission (Privacy & Security > Accessibility, or Device Control and Data Access)")
    Thread.sleep(forTimeInterval: 10)
    exit(0)
}

let types: [CGEventType] = [.keyDown, .leftMouseDown, .leftMouseUp, .rightMouseDown, .rightMouseUp,
                            .otherMouseDown, .otherMouseUp, .leftMouseDragged, .rightMouseDragged, .otherMouseDragged]
let mask = types.reduce(CGEventMask(0)) { $0 | (CGEventMask(1) << CGEventMask($1.rawValue)) }
guard let tap = CGEvent.tapCreate(tap: .cgSessionEventTap, place: .headInsertEventTap, options: .defaultTap,
                                  eventsOfInterest: mask, callback: callback, userInfo: nil) else {
    log("could not start: Accessibility permission is missing"); exit(1)
}
tapRef = tap
let src = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
CFRunLoopAddSource(CFRunLoopGetCurrent(), src, .commonModes)
CGEvent.tapEnable(tap: tap, enable: true)
log("Typing Guard running (guard window \(guardWindow)s)")
CFRunLoopRun()
