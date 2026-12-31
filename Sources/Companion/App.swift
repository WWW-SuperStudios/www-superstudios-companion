import AppKit
import SwiftUI

@main
@MainActor
final class CompanionApp: NSObject, NSApplicationDelegate {
  private var panel: IslandWindow?
  static func main() throws {
    let app = NSApplication.shared
    app.setActivationPolicy(.accessory)
    if CommandLine.arguments.dropFirst().first == "--artwork" {
      guard CommandLine.arguments.count == 3 else {
        throw MediaProblem("Usage: SuperStudiosCompanion [--artwork NEW_DIRECTORY]")
      }
      try Artwork.export(URL(fileURLWithPath: CommandLine.arguments[2]))
      return
    }
    let delegate = CompanionApp()
    app.delegate = delegate
    withExtendedLifetime(delegate) { app.run() }
  }
  func applicationDidFinishLaunching(_ notification: Notification) {
    let window = IslandWindow()
    panel = window
    NotificationCenter.default.addObserver(
      self, selector: #selector(place),
      name: NSApplication.didChangeScreenParametersNotification, object: nil)
    let events = NSWorkspace.shared.notificationCenter
    for name in [NSWorkspace.didWakeNotification, NSWorkspace.sessionDidBecomeActiveNotification] {
      events.addObserver(self, selector: #selector(place), name: name, object: nil)
    }
    for name in [NSWorkspace.willSleepNotification, NSWorkspace.sessionDidResignActiveNotification]
    {
      events.addObserver(self, selector: #selector(hide), name: name, object: nil)
    }
    place()
  }
  @objc func place() { panel?.place() }
  @objc func hide() { panel?.suspend() }
}

final class IslandHost: NSHostingView<Island> {
  override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
  override func updateTrackingAreas() {
    super.updateTrackingAreas()
    if !trackingAreas.contains(where: { $0.owner === self }) {
      addTrackingArea(
        NSTrackingArea(
          rect: .zero,
          options: [
            .activeAlways, .inVisibleRect,
            .mouseEnteredAndExited, .mouseMoved,
          ], owner: self))
    }
  }
  override func mouseEntered(with event: NSEvent) { (window as? IslandWindow)?.track() }
  override func mouseExited(with event: NSEvent) { (window as? IslandWindow)?.track() }
}

final class IslandWindow: NSPanel {
  let model = Desk()
  private var center: CGFloat = 0
  private var ceiling: CGFloat = 0
  private var compact = CGSize.zero
  private var motion: CADisplayLink?
  private var monitor: Any?
  private var pending: Task<Void, Never>?
  private var old = CGSize.zero
  private var start: CFTimeInterval = 0

  init() {
    super.init(
      contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel],
      backing: .buffered, defer: false)
    isReleasedWhenClosed = false
    isOpaque = false
    backgroundColor = .clear
    hasShadow = false
    hidesOnDeactivate = false
    level = NSWindow.Level(rawValue: NSWindow.Level.statusBar.rawValue + 1)
    collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]
    animationBehavior = .none
    acceptsMouseMovedEvents = true
    let host = IslandHost(rootView: Island(desk: model))
    host.sizingOptions = []
    contentView = host
    model.unpin = { [weak self] in self?.track() }
    model.media.onPicker = { [weak self] in self?.track() }
    model.reveal = { [weak self] in self?.transition(true) }
    model.close = { [weak self] in
      self?.model.pinned = false
      self?.transition(false)
    }
    model.noticeSize = { [weak self] in
      guard let self, !model.open else { return }
      transition(false)
    }
    model.system.start { [weak self] message in self?.model.notify(message) }
    monitor = NSEvent.addGlobalMonitorForEvents(matching: .mouseMoved) { [weak self] _ in
      self?.track()
    }
    if monitor == nil { NSLog("Pointer monitoring unavailable. Use the panel directly.") }
  }

  override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect {
    frameRect
  }

  private var folded: CGSize {
    CGSize(width: compact.width + (model.notice == nil ? 0 : 120), height: compact.height)
  }

  func suspend() {
    model.open = false
    model.pinned = false
    motion?.invalidate()
    motion = nil
    pending?.cancel()
    pending = nil
    orderOut(nil)
  }
  func place() {
    guard
      let screen = NSScreen.screens.first(where: { $0.safeAreaInsets.top > 0 })
        ?? NSScreen.screens.first
    else { return }
    motion?.invalidate()
    pending?.cancel()
    pending = nil
    model.open = false
    model.pinned = false
    if let left = screen.auxiliaryTopLeftArea, let right = screen.auxiliaryTopRightArea,
      screen.safeAreaInsets.top > 0, right.minX > left.maxX
    {
      center = (left.maxX + right.minX) / 2
      ceiling = screen.frame.maxY
      compact = CGSize(width: right.minX - left.maxX + 80, height: screen.safeAreaInsets.top)
    } else {
      center = screen.frame.midX
      ceiling = screen.visibleFrame.maxY
      compact = CGSize(width: 160, height: 28)
    }
    apply(folded)
    orderFrontRegardless()
    track()
  }

  func track() {
    guard isVisible else { return }
    let p = NSEvent.mouseLocation
    // While folding, only a deliberate return to the compact target reopens the panel.
    let hit = model.open ? frame.size : folded
    let inside =
      abs(p.x - center) <= hit.width / 2 - 7 && p.y <= ceiling && p.y >= ceiling - hit.height
    if inside || model.pinned || model.media.keepOpen || model.dragging {
      pending?.cancel()
      pending = nil
      if !model.open { transition(true) }
    } else if pending == nil && model.open {
      pending = Task { [weak self] in
        do { try await Task.sleep(for: .milliseconds(165)) } catch { return }
        guard let self else { return }
        pending = nil
        if !model.pinned && !model.media.keepOpen && !model.dragging { transition(false) }
      }
    }
  }

  override func sendEvent(_ event: NSEvent) {
    if event.type == .mouseMoved { track() }
    if event.type == .leftMouseDown && !model.open {
      model.pinned = true
      transition(true)
      return
    }
    if event.type == .rightMouseDown
      && (!model.open || frame.height - event.locationInWindow.y < 38)
    {
      let menu = NSMenu()
      menu.addItem(
        withTitle: model.pinned ? "Unpin" : "Keep open",
        action: #selector(pin), keyEquivalent: ""
      ).target = self
      menu.addItem(
        withTitle: "Quit WWW SuperStudios Companion", action: #selector(NSApplication.terminate(_:)),
        keyEquivalent: "q")
      if let contentView { NSMenu.popUpContextMenu(menu, with: event, for: contentView) }
      track()
      return
    }
    super.sendEvent(event)
  }
  @objc private func pin() { model.togglePin() }
  private func transition(_ open: Bool) {
    if open && model.open { return }
    old = frame.size
    if open && !model.open {
      pending?.cancel()
      pending = nil
    }
    model.open = open
    start = CACurrentMediaTime()
    motion?.invalidate()
    guard let screen, !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion else {
      apply(open ? Island.size : folded)
      if open { model.planner.reload() }
      return
    }
    let link = screen.displayLink(target: self, selector: #selector(step))
    motion = link
    link.add(to: .main, forMode: .common)
    step()
  }
  @objc private func step() {
    let opening = model.open
    let t = min(1, (CACurrentMediaTime() - start + 0.003) / (opening ? 0.39 : 0.24))
    let target = opening ? Island.size : folded
    if t >= 1 {
      motion?.invalidate()
      motion = nil
      apply(target)
      if opening { model.planner.reload() }
      return
    }
    let spring = 1 - exp(-8 * t) * (cos(7 * t) + (8 / 7) * sin(7 * t))
    let w = opening ? 1 - pow(1 - t, 5) : t * t * (3 - 2 * t)
    let h = opening ? spring : 1 - pow(1 - t, 3)
    apply(
      CGSize(
        width: old.width + (target.width - old.width) * w,
        height: old.height + (target.height - old.height) * h))
  }
  private func apply(_ size: CGSize) {
    let w = size.width.rounded()
    let h = size.height.rounded()
    guard w != frame.width || h != frame.height || frame.midX != center || frame.maxY != ceiling
    else { return }
    setFrame(CGRect(x: center - w / 2, y: ceiling - h, width: w, height: h), display: true)
  }
}
