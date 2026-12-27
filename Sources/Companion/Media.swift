import AVFoundation
import Carbon
import SwiftUI
import UniformTypeIdentifiers

struct Cue: Identifiable {
  let id = UUID()
  let time: Double
  let text: String

  static func parse(_ text: String) throws -> [Cue] {
    let lines = text.split(whereSeparator: \.isNewline)
    let offset =
      lines.compactMap { $0.firstMatch(of: /\[offset:([+-]?\d+)\]/).flatMap { Double($0.1) } }.first
      ?? 0
    var result = [Cue]()
    for line in lines {
      let stamps = line.matches(of: /\[(\d+):(\d{1,2}(?:\.\d+)?)\]/)
      guard let last = stamps.last else { continue }
      let words = String(line[last.range.upperBound...]).trimmingCharacters(in: .whitespaces)
      for stamp in stamps {
        guard let min = Double(stamp.1), let sec = Double(stamp.2), sec < 60 else { continue }
        let time = min * 60 + sec - offset / 1000
        if time.isFinite { result.append(Cue(time: time, text: words)) }
      }
    }
    guard !result.isEmpty else { throw MediaProblem("No timed lines in this LRC file") }
    return result.sorted { $0.time < $1.time }
  }
}

struct MediaProblem: LocalizedError {
  let errorDescription: String?
  init(_ reason: String) { errorDescription = reason }
}

@MainActor final class Media: NSObject, ObservableObject, AVAudioPlayerDelegate {
  @Published var title = "Choose audio"
  @Published var artist = "File or Spotify"
  @Published var duration = 0.0
  @Published var counter = Counter()
  @Published var lyrics: [Cue] = []
  @Published var problem: String?
  @Published var spotify = false
  @Published var artwork: NSImage?
  @Published var busy = false
  var keepOpen = false { didSet { onPicker?() } }
  var onPicker: (() -> Void)?
  var ready: Bool { duration > 0 }
  var example = false
  var illustrationPlaying = false
  var queued: Action?
  nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
    let id = ObjectIdentifier(player)
    Task { @MainActor in
      guard let local, ObjectIdentifier(local) == id else { return }
      counter = Counter(seconds: duration)
      if !flag { fail("Playback stopped unexpectedly") }
    }
  }
  nonisolated func audioPlayerDecodeErrorDidOccur(_ player: AVAudioPlayer, error: Error?) {
    let id = ObjectIdentifier(player)
    let message = error?.localizedDescription ?? "Audio decode failed"
    Task { @MainActor in
      guard let local, ObjectIdentifier(local) == id else { return }
      disconnect()
      fail(message)
    }
  }
  private var local: AVAudioPlayer?
  private var trackID = ""
  private var poll: Task<Void, Never>?
  var playing: Bool { illustrationPlaying || counter.since != nil }
  func position(_ now: Date) -> Double {
    if let local { return !playing && counter.seconds >= duration ? duration : local.currentTime }
    return min(duration, counter.read(now))
  }

  func choose(lyricsOnly: Bool = false) {
    keepOpen = true
    defer { keepOpen = false }
    let picker = NSOpenPanel()
    picker.allowedContentTypes =
      lyricsOnly ? [UTType(filenameExtension: "lrc") ?? .plainText] : [.audio]
    guard picker.runModal() == .OK, let url = picker.url else { return }
    do {
      if lyricsOnly {
        try loadLyrics(url)
        return
      }
      let player = try AVAudioPlayer(contentsOf: url)
      guard player.prepareToPlay(), player.duration > 0 else {
        throw MediaProblem("Audio could not be prepared")
      }
      disconnect()
      player.delegate = self
      local = player
      title = url.deletingPathExtension().lastPathComponent
      artist = "Local audio"
      let identity = ObjectIdentifier(player)
      Task {
        do {
          let tags = try await AVURLAsset(url: url).load(.commonMetadata)
          for tag in tags {
            switch tag.commonKey {
            case .commonKeyArtist, .commonKeyTitle:
              guard let name = try await tag.load(.stringValue), !name.isEmpty,
                let local, ObjectIdentifier(local) == identity
              else { continue }
              if tag.commonKey == .commonKeyArtist { artist = name } else { title = name }
            case .commonKeyArtwork:
              guard let bytes = try await tag.load(.dataValue), let local,
                ObjectIdentifier(local) == identity
              else { continue }
              guard let image = NSImage(data: bytes) else {
                throw MediaProblem("Unreadable album artwork")
              }
              artwork = image
            default: break
            }
          }
        } catch { NSLog("Audio metadata: %@", error.localizedDescription) }
      }
      duration = player.duration
      counter = Counter()
      let lrc = url.deletingPathExtension().appendingPathExtension("lrc")
      if FileManager.default.fileExists(atPath: lrc.path) { try loadLyrics(lrc) }
    } catch { fail(error.localizedDescription) }
  }
  func loadLyrics(_ url: URL) throws {
    guard let bytes = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize, bytes <= 2_000_000
    else {
      throw MediaProblem("Choose an LRC file under 2 MB")
    }
    lyrics = try Cue.parse(String(contentsOf: url, encoding: .utf8))
    problem = nil
  }
  func fail(_ text: String) {
    NSLog("Media: %@", text)
    problem = text
  }
  func toggle() {
    if spotify {
      send(.toggle)
      return
    }
    guard ready else {
      choose()
      return
    }
    if position(.now) >= duration { seek(0) }
    if let local {
      if local.isPlaying {
        local.pause()
      } else if !local.play() {
        fail("Audio output unavailable")
        return
      }
      counter = Counter(seconds: local.currentTime, since: local.isPlaying ? .now : nil)
    }
  }
  func seek(_ time: Double) {
    let t = max(0, min(time, duration))
    if spotify {
      send(.seek(t))
      return
    }
    local?.currentTime = t
    counter = Counter(seconds: t, since: playing ? Date() : nil)
  }
  func skip(_ next: Bool) {
    if spotify { send(next ? .next : .back) } else { seek(position(.now) + (next ? 15 : -15)) }
  }
  func disconnect() {
    poll?.cancel()
    queued = nil
    counter = Counter()
    duration = 0
    title = "Choose audio"
    artist = "File or Spotify"
    local?.delegate = nil
    local?.stop()
    local = nil
    spotify = false
    busy = false
    lyrics = []
    artwork = nil
    trackID = ""
    problem = nil
  }
  func connect() {
    guard
      !NSRunningApplication.runningApplications(withBundleIdentifier: "com.spotify.client").isEmpty
    else {
      fail("Open Spotify and select a track first")
      return
    }
    disconnect()
    spotify = true
    title = "Spotify"
    artist = "Connecting…"
    counter = Counter()
    send(.authorize)
  }
  enum Action {
    case authorize, read, toggle, next, back
    case seek(Double)
  }
  func send(_ action: Action) {
    guard !busy else {
      queued = action
      return
    }
    busy = true
    poll?.cancel()
    poll = Task {
      do {
        let snapshot = try await SpotifyBridge.shared.perform(action)
        guard !Task.isCancelled else { return }
        busy = false
        if snapshot.id != trackID {
          trackID = snapshot.id
          lyrics = []
          artwork = nil
          if let url = URL(string: snapshot.art), url.scheme == "https", url.host == "i.scdn.co" {
            Task {
              do {
                let (bytes, _) = try await URLSession.shared.data(from: url)
                guard trackID == snapshot.id else { return }
                guard let image = NSImage(data: bytes) else {
                  throw MediaProblem("Invalid cover art")
                }
                artwork = image
              } catch { NSLog("Cover art unavailable: %@", error.localizedDescription) }
            }
          }
        }
        title = snapshot.name
        artist = snapshot.artist
        duration = snapshot.duration
        counter = Counter(seconds: snapshot.time, since: snapshot.playing ? .now : nil)
        if let action = queued {
          queued = nil
          send(action)
          return
        }
        try await Task.sleep(for: .seconds(2))
        if !Task.isCancelled && spotify { send(.read) }
      } catch {
        guard !Task.isCancelled else { return }
        disconnect()
        counter = Counter()
        title = "Spotify disconnected"
        artist = "Choose a source"
        fail(error.localizedDescription)
      }
    }
  }
}

private actor SpotifyBridge {
  static let shared = SpotifyBridge()
  struct Snapshot: Sendable {
    let id: String, name: String, artist: String, duration: Double, time: Double, playing: Bool,
      art: String
  }

  typealias Descriptor = NSAppleEventDescriptor

  // The desktop app's scripting dictionary uses four-character Apple Event codes.
  func code(_ name: String) -> UInt32 { name.utf8.reduce(0) { $0 << 8 | UInt32($1) } }
  func property(_ name: String, of parent: Descriptor = .null()) throws -> Descriptor {
    let record = Descriptor.record()
    record.setDescriptor(Descriptor(typeCode: code("prop")), forKeyword: code("want"))
    record.setDescriptor(Descriptor(enumCode: code("prop")), forKeyword: code("form"))
    record.setDescriptor(Descriptor(typeCode: code(name)), forKeyword: code("seld"))
    record.setDescriptor(parent, forKeyword: code("from"))
    guard let spec = record.coerce(toDescriptorType: code("obj ")) else {
      throw MediaProblem("Invalid Spotify property")
    }
    return spec
  }
  func perform(_ action: Media.Action) throws -> Snapshot {
    guard
      let client = NSRunningApplication.runningApplications(
        withBundleIdentifier: "com.spotify.client"
      ).first
    else {
      throw MediaProblem("Spotify is closed")
    }
    let target = Descriptor(processIdentifier: client.processIdentifier)
    func send(
      _ suite: String, _ command: String, _ object: Descriptor? = nil, _ value: Descriptor? = nil
    ) throws -> Descriptor {
      let event = Descriptor(
        eventClass: code(suite), eventID: code(command), targetDescriptor: target, returnID: -1,
        transactionID: 0)
      if let object { event.setParam(object, forKeyword: code("----")) }
      if let value { event.setParam(value, forKeyword: code("data")) }
      let reply = try event.sendEvent(options: [.waitForReply, .neverInteract], timeout: 4)
      if let err = reply.paramDescriptor(forKeyword: code("errn")), err.int32Value != 0 {
        throw MediaProblem(
          reply.paramDescriptor(forKeyword: code("errs"))?.stringValue
            ?? "Spotify error \(err.int32Value)")
      }
      return reply.paramDescriptor(forKeyword: code("----")) ?? .null()
    }
    switch action {
    case .authorize:
      let result = AEDeterminePermissionToAutomateTarget(
        target.aeDesc, typeWildCard, typeWildCard, true)
      guard result == noErr else {
        throw MediaProblem("Allow Spotify in Privacy & Security → Automation (\(result))")
      }
    case .read: break
    case .toggle: _ = try send("spfy", "PlPs")
    case .next: _ = try send("spfy", "Next")
    case .back: _ = try send("spfy", "Prev")
    case .seek(let position):
      _ = try send("core", "setd", property("pPos"), Descriptor(double: position))
    }
    let track = try property("pTrk")
    func get(_ key: String, of parent: Descriptor = .null()) throws -> Descriptor {
      try send("core", "getd", property(key, of: parent))
    }
    guard let id = try get("ID  ", of: track).stringValue,
      let name = try get("pnam", of: track).stringValue,
      let artist = try get("pArt", of: track).stringValue
    else { throw MediaProblem("Select a track in Spotify") }
    let duration = try get("pDur", of: track).doubleValue
    let time = try get("pPos").doubleValue
    guard duration > 0, duration.isFinite, time.isFinite else {
      throw MediaProblem("Track timing unavailable")
    }
    let state = try get("pPlS")
    let artwork: String
    do { artwork = try get("aUrl", of: track).stringValue ?? "" } catch {
      NSLog("Spotify artwork: %@", error.localizedDescription)
      artwork = ""
    }
    return Snapshot(
      id: id, name: name, artist: artist, duration: duration > 10000 ? duration / 1000 : duration,
      time: max(0, time), playing: state.enumCodeValue == code("kPSP"), art: artwork)
  }
}
