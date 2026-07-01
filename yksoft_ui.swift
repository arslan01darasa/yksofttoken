import AppKit
import ApplicationServices

let staticCode = "cccccbkedhvtgrrfrkbcblvjuhiuetbuvuchkvtukvnn"
let countdownSeconds = 5
let pressReturn = true

final class YubiKeyButton: NSButton {
    override var acceptsFirstResponder: Bool { false }
}

final class YubiKeyApp: NSObject, NSApplicationDelegate {
    private var window: NSWindow!
    private var statusLabel: NSTextField!
    private var remainingSeconds = countdownSeconds
    private var isRunning = false

    private let projectDirectory: URL
    private let uiDirectory: URL

    override init() {
        let executable = URL(fileURLWithPath: CommandLine.arguments[0]).resolvingSymlinksInPath()
        let macOSDirectory = executable.deletingLastPathComponent()
        let appDirectory = macOSDirectory.deletingLastPathComponent().deletingLastPathComponent()
        let appParent = appDirectory.deletingLastPathComponent()

        if appDirectory.pathExtension == "app" {
            projectDirectory = appParent
        } else {
            projectDirectory = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
        }
        uiDirectory = projectDirectory.appendingPathComponent("UI")
        super.init()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        guard
            let background = NSImage(contentsOf: uiDirectory.appendingPathComponent("Background.png")),
            let buttonImage = NSImage(contentsOf: uiDirectory.appendingPathComponent("BUTTON.png")),
            let overlayImage = NSImage(contentsOf: uiDirectory.appendingPathComponent("OVER LAY .png"))
        else {
            showErrorAndQuit("Missing UI images in \(uiDirectory.path)")
            return
        }

        let size = background.size
        window = NSWindow(
            contentRect: NSRect(origin: .zero, size: size),
            styleMask: [.titled, .closable, .miniaturizable],
            backing: .buffered,
            defer: false
        )
        window.title = "YubiKey"
        window.isReleasedWhenClosed = false
        window.center()

        let root = NSView(frame: NSRect(origin: .zero, size: size))
        root.wantsLayer = true
        root.layer?.backgroundColor = NSColor.black.cgColor

        let backgroundView = NSImageView(frame: root.bounds)
        backgroundView.image = background
        backgroundView.imageScaling = .scaleNone
        root.addSubview(backgroundView)

        let overlayView = NSImageView(frame: topLeftRect(x: 54, y: 176, width: 131, height: 140, containerHeight: size.height))
        overlayView.image = overlayImage
        overlayView.imageScaling = .scaleNone
        root.addSubview(overlayView)

        let button = YubiKeyButton(frame: topLeftRect(x: 60, y: 186, width: 119, height: 120, containerHeight: size.height))
        button.image = buttonImage
        button.imageScaling = .scaleNone
        button.isBordered = false
        button.target = self
        button.action = #selector(touchButton)
        root.addSubview(button)

        statusLabel = NSTextField(labelWithString: "")
        statusLabel.frame = NSRect(x: 0, y: 38, width: size.width, height: 24)
        statusLabel.alignment = .center
        statusLabel.font = NSFont.boldSystemFont(ofSize: 12)
        statusLabel.textColor = NSColor(calibratedRed: 0.97, green: 0.83, blue: 0.30, alpha: 1)
        statusLabel.backgroundColor = .clear
        root.addSubview(statusLabel)

        window.contentView = root
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    private func topLeftRect(x: CGFloat, y: CGFloat, width: CGFloat, height: CGFloat, containerHeight: CGFloat) -> NSRect {
        NSRect(x: x, y: containerHeight - y - height, width: width, height: height)
    }

    @objc private func touchButton() {
        guard !isRunning else { return }
        isRunning = true
        guard accessibilityIsAllowed(prompt: true) else {
            copyCode()
            statusLabel.stringValue = "Allow Accessibility"
            isRunning = false
            return
        }
        remainingSeconds = countdownSeconds
        copyCode()
        tick()
    }

    private func tick() {
        if remainingSeconds <= 0 {
            statusLabel.stringValue = "Typing..."
            window.orderOut(nil)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                self.typeCode()
            }
            return
        }

        statusLabel.stringValue = "Click field: \(remainingSeconds)"
        remainingSeconds -= 1
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            self.tick()
        }
    }

    private func copyCode() {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(staticCode, forType: .string)
    }

    private func typeCode() {
        guard accessibilityIsAllowed(prompt: true), postText(staticCode) else {
            window.makeKeyAndOrderFront(nil)
            NSApp.activate(ignoringOtherApps: true)
            statusLabel.stringValue = "Allow Accessibility"
            isRunning = false
            return
        }

        if pressReturn {
            postKey(virtualKey: 36)
        }

        NSApp.terminate(nil)
    }

    private func showErrorAndQuit(_ message: String) {
        let alert = NSAlert()
        alert.messageText = "YubiKey UI cannot start"
        alert.informativeText = message
        alert.runModal()
        NSApp.terminate(nil)
    }
}

func accessibilityIsAllowed(prompt: Bool) -> Bool {
    let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: prompt] as CFDictionary
    return AXIsProcessTrustedWithOptions(options)
}

@discardableResult
func postText(_ text: String) -> Bool {
    for character in text {
        guard let keyCode = keyCodeForLowercaseAscii(character) else {
            return false
        }
        postKey(virtualKey: keyCode)
        usleep(15_000)
    }

    return true
}

func keyCodeForLowercaseAscii(_ character: Character) -> CGKeyCode? {
    switch character {
    case "a": return 0
    case "s": return 1
    case "d": return 2
    case "f": return 3
    case "h": return 4
    case "g": return 5
    case "z": return 6
    case "x": return 7
    case "c": return 8
    case "v": return 9
    case "b": return 11
    case "q": return 12
    case "w": return 13
    case "e": return 14
    case "r": return 15
    case "y": return 16
    case "t": return 17
    case "o": return 31
    case "u": return 32
    case "i": return 34
    case "p": return 35
    case "l": return 37
    case "j": return 38
    case "k": return 40
    case "n": return 45
    case "m": return 46
    default: return nil
    }
}

func postKey(virtualKey: CGKeyCode) {
    guard let source = CGEventSource(stateID: .hidSystemState) else {
        return
    }

    let keyDown = CGEvent(keyboardEventSource: source, virtualKey: virtualKey, keyDown: true)
    keyDown?.post(tap: .cghidEventTap)

    let keyUp = CGEvent(keyboardEventSource: source, virtualKey: virtualKey, keyDown: false)
    keyUp?.post(tap: .cghidEventTap)
}

func smokeTest() -> Int32 {
    let cwd = URL(fileURLWithPath: FileManager.default.currentDirectoryPath)
    let uiDirectory = cwd.appendingPathComponent("UI")
    let names = ["Background.png", "BUTTON.png", "OVER LAY .png"]
    for name in names {
        guard NSImage(contentsOf: uiDirectory.appendingPathComponent(name)) != nil else {
            fputs("Missing or unreadable \(name)\n", stderr)
            return 1
        }
    }
    print("Swift UI smoke test passed")
    return 0
}

if CommandLine.arguments.contains("--smoke-test") {
    exit(smokeTest())
}

if CommandLine.arguments.contains("--type-now") {
    guard accessibilityIsAllowed(prompt: true) else {
        fputs("Accessibility permission is required\n", stderr)
        exit(2)
    }
    exit(postText(staticCode) ? 0 : 1)
}

let app = NSApplication.shared
let delegate = YubiKeyApp()
app.delegate = delegate
app.setActivationPolicy(.regular)
app.run()
