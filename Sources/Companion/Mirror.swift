import AVFoundation
import SwiftUI

// The session is configured before use. Only the serial queue starts and stops it.
final class CameraFeed: @unchecked Sendable {
  let session = AVCaptureSession()
  private let queue = DispatchQueue(label: "companion.camera")
  init() throws {
    guard let camera = AVCaptureDevice.default(for: .video) else {
      throw MediaProblem("No camera available")
    }
    let input = try AVCaptureDeviceInput(device: camera)
    guard session.canAddInput(input) else { throw MediaProblem("Camera input unavailable") }
    session.addInput(input)
    if session.canSetSessionPreset(.medium) { session.sessionPreset = .medium }
  }
  func start() { queue.async { [self] in session.startRunning() } }
  func stop() { queue.async { [self] in session.stopRunning() } }
}

struct Reflection: NSViewRepresentable {
  let feed: CameraFeed
  func makeNSView(context: Context) -> NSView {
    let view = NSView()
    let preview = AVCaptureVideoPreviewLayer(session: feed.session)
    preview.videoGravity = .resizeAspectFill
    if let connection = preview.connection, connection.isVideoMirroringSupported {
      connection.automaticallyAdjustsVideoMirroring = false
      connection.isVideoMirrored = true
    }
    view.layer = preview
    view.wantsLayer = true
    feed.start()
    return view
  }
  func updateNSView(_ nsView: NSView, context: Context) {}
  static func dismantleNSView(_ nsView: NSView, coordinator: ()) {
    (nsView.layer as? AVCaptureVideoPreviewLayer)?.session = nil
  }
}

struct Mirror: View {
  @ObservedObject var desk: Desk
  @State private var feed: CameraFeed?
  @State private var problem: String?
  @State private var pending = false
  var body: some View {
    ZStack(alignment: .topTrailing) {
      if let feed {
        Reflection(feed: feed).clipShape(RoundedRectangle(cornerRadius: 16))
        Button {
          stop()
        } label: {
          Image(systemName: "xmark").tile(26, .black.opacity(0.7))
        }.help("Stop mirror").padding(6)
      } else {
        VStack(spacing: 6) {
          if let problem { Text(problem).foregroundStyle(.orange).lineLimit(2).help(problem) }
          Button {
            pending = true
          } label: {
            Label("Start mirror", systemImage: "web.camera").foregroundStyle(.cyan)
          }
          .disabled(pending).help("Preview your camera on this Mac")
        }
      }
    }.task(id: pending) {
      guard pending, desk.open else { return }
      defer { pending = false }
      guard await AVCaptureDevice.requestAccess(for: .video) else {
        problem = "Camera permission required"
        return
      }
      guard !Task.isCancelled, desk.open, desk.page == .stopwatch else { return }
      do {
        problem = nil
        feed = try CameraFeed()
      } catch {
        problem = error.localizedDescription
        NSLog("Camera: %@", error.localizedDescription)
      }
    }.onDisappear { stop() }.onChange(of: desk.open) { _, open in if !open { stop() } }
      .onReceive(
        NSWorkspace.shared.notificationCenter.publisher(for: NSWorkspace.willSleepNotification)
      ) { _ in stop() }
      .onReceive(NotificationCenter.default.publisher(for: .AVCaptureSessionRuntimeError)) {
        notice in
        if let feed, notice.object as? AVCaptureSession === feed.session {
          problem = "Camera stopped unexpectedly"
          stop()
        }
      }
  }
  func stop() {
    pending = false
    feed?.stop()
    feed = nil
  }
}
