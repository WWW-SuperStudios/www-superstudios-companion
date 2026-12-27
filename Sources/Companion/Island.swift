import SwiftUI

enum Page: String, CaseIterable {
  case home, lyrics, weather, timer, shelf, agents, activity, stopwatch, settings
}

@MainActor final class Desk: ObservableObject {
  @Published var open = false
  @Published var pinned = false
  @Published var page = Page.home
  @Published var metric = 0
  @Published var provider = 0
  @Published var files: [URL] = []
  let media = Media()
  let weather = WeatherModel()
  let planner = Planner()
  let system = Monitor()
  let usage = Usage()
  @Published var laps: [Double] = []
  @Published var length = 1500.0
  @Published var notice: String?
  @Published var dragging = false
  var example = false
  var close: () -> Void = {}
  var reveal: () -> Void = {}
  var noticeSize: () -> Void = {}
  private var dismissal: Task<Void, Never>?
  private var alarm: Task<Void, Never>?
  func notify(_ text: String) {
    dismissal?.cancel()
    notice = text
    noticeSize()
    dismissal = Task {
      do { try await Task.sleep(for: .seconds(4)) } catch { return }
      notice = nil
      noticeSize()
    }
  }
  func updateTimer(reset: Bool = false) {
    alarm?.cancel()
    if reset {
      timer = Counter()
      return
    }
    if timer.read() >= length { timer = Counter() }
    timer.toggle()
    if timer.since != nil {
      alarm = Task {
        do { try await Task.sleep(for: .seconds(max(0, length - timer.read()))) } catch { return }
        timer = Counter(seconds: length)
        notify("Time’s up")
      }
    }
  }
  func shelve(_ urls: [URL]) -> Bool {
    let valid = urls.filter(\.isFileURL)
    guard !valid.isEmpty else { return false }
    for url in valid where !files.contains(url) { files.append(url) }
    page = .shelf
    reveal()
    return true
  }
  @Published var timer = Counter()
  @Published var watch = Counter()
  @Published var day = Date()
  var unpin: () -> Void = {}
  func togglePin() {
    pinned.toggle()
    unpin()
  }
}

struct Counter {
  var seconds: Double = 0
  var since: Date?
  func read(_ now: Date = .now) -> Double {
    seconds + (since.map { max(0, now.timeIntervalSince($0)) } ?? 0)
  }
  mutating func toggle() {
    seconds = read()
    since = since == nil ? .now : nil
  }
  static func label(_ number: Double) -> String {
    let s = Int(min(99_999_999, max(0, number)))
    return String(format: "%02d:%02d", s / 60, s % 60)
  }
}

struct Notch: Shape {
  func path(in rect: CGRect) -> Path {
    let w = rect.width
    let h = rect.height
    let r = min(28, h * 0.36)
    return Path { p in
      p.move(to: .zero)
      p.addQuadCurve(to: CGPoint(x: 8, y: 8), control: CGPoint(x: 8, y: 0))
      p.addLine(to: CGPoint(x: 8, y: h - r))
      p.addQuadCurve(to: CGPoint(x: 8 + r, y: h), control: CGPoint(x: 8, y: h))
      p.addLine(to: CGPoint(x: w - 8 - r, y: h))
      p.addQuadCurve(to: CGPoint(x: w - 8, y: h - r), control: CGPoint(x: w - 8, y: h))
      p.addLine(to: CGPoint(x: w - 8, y: 8))
      p.addQuadCurve(to: CGPoint(x: w, y: 0), control: CGPoint(x: w - 8, y: 0))
      p.closeSubpath()
    }
  }
}

struct Highlight: ButtonStyle {
  @State private var over = false
  func makeBody(configuration: Configuration) -> some View {
    configuration.label.contentShape(Rectangle())
      .brightness(over ? 0.13 : 0)
      .opacity(configuration.isPressed ? 0.65 : 1)
      .onHover { over = $0 }
  }
}

extension View {
  func tile(_ size: CGFloat = 26, _ color: Color = .white.opacity(0.08)) -> some View {
    frame(width: size, height: size).background(color, in: Circle())
  }
}

struct Island: View {
  static let size = CGSize(width: 536, height: 216)
  @ObservedObject var desk: Desk
  @Environment(\.accessibilityReduceMotion) var reduced
  var body: some View {
    GeometryReader { space in
      let amount = min(1, max(0, (space.size.height - 30) / 180))
      ZStack(alignment: .top) {
        Color.black
        if amount < 0.55 {
          Wings(desk: desk, media: desk.media)
            .frame(height: min(space.size.height, 32))
            .opacity(max(0, 1 - amount * 1.85))
        }
        if amount > 0.15 {
          VStack(spacing: 6) {
            toolbar.frame(height: 28)
            Group {
              switch desk.page {
              case .home, .weather, .timer, .lyrics:
                HStack(spacing: 20) {
                  Player(desk: desk, media: desk.media)
                  switch desk.page {
                  case .weather: Weather(model: desk.weather)
                  case .lyrics: Lines(media: desk.media)
                  case .timer: ClockFace(desk: desk)
                  default: Agenda(planner: desk.planner)
                  }
                }.background {
                  if desk.page == .lyrics {
                    LinearGradient(
                      colors: [.gold.opacity(0.26), .red.opacity(0.19), .purple.opacity(0.19)],
                      startPoint: .topLeading, endPoint: .bottomTrailing
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 20)).padding(.horizontal, -9)
                  }
                }
              case .agents: Agents(desk: desk, usage: desk.usage)
              case .activity: Activity(desk: desk, monitor: desk.system)
              case .stopwatch:
                HStack(spacing: 16) {
                  ClockFace(desk: desk)
                  LapList(desk: desk)
                }
              case .shelf: Shelf(desk: desk)
              case .settings: settings
              }
            }
            .id(desk.page)
            .overlay(alignment: .bottom) {
              if let text = desk.notice {
                Text(text).bold().padding(7).foregroundStyle(.black).background(
                  Color.gold, in: Capsule()
                ).allowsHitTesting(false)
              }
            }
            .frame(width: 484, height: 164)
            .transition(.opacity)
          }
          .padding(.top, 6).frame(width: 520, height: 216, alignment: .top)
          .scaleEffect(min(0.91 + amount * 0.09, space.size.width / 520), anchor: .top)
          .opacity(min(1, (amount - 0.15) * 1.5))
          .allowsHitTesting(amount > 0.85)
          .animation(reduced ? nil : .easeOut(duration: 0.16), value: desk.page)
        }
      }
      .frame(width: space.size.width, height: space.size.height, alignment: .top)
      .clipShape(Notch()).contentShape(Notch())
    }
    .ignoresSafeArea()
    .modifier(ShelfDrop(desk: desk))
    .environment(\.colorScheme, .dark)
    .foregroundStyle(.white)
    .font(.system(size: 13, weight: .medium))
    .lineLimit(1)
    .buttonStyle(Highlight())
  }

  func key(_ icon: String, _ page: Page, _ tint: Color = .white) -> some View {
    let selected = desk.page == page
    return Button {
      desk.page = selected ? .home : page
    } label: {
      Image(systemName: icon).font(.system(size: 14, weight: .semibold))
        .foregroundStyle(selected ? tint : .white)
        .tile(26, selected ? tint.opacity(0.18) : .white.opacity(0.075))
    }.help(page.rawValue.capitalized)
  }

  var toolbar: some View {
    HStack(spacing: 4) {
      Button {
        desk.page = .home
      } label: {
        Emblem().frame(width: 29, height: 29).background(Color.gold.opacity(0.12), in: Circle())
      }.help("Home")
      key("tray.fill", .shelf)
      if [.agents, .activity, .stopwatch].contains(desk.page) {
        key("waveform.path.ecg", .activity, .teal)
        key("stopwatch", .stopwatch, .cyan)
      } else {
        key("timer", .timer, .purple)
        key("cloud.sun.fill", .weather, .yellow)
      }
      Spacer()
      Button {
        desk.page = desk.page == .agents ? .home : .agents
      } label: {
        HStack(spacing: 4) {
          Image(systemName: "sparkle").font(.system(size: 14, weight: .bold)).foregroundStyle(
            Color.gold)
          Text("Agents").font(.system(size: 12, weight: .semibold))
        }.padding(.leading, 6).padding(.trailing, 8).frame(height: 26).background(
          .white.opacity(0.09), in: Capsule())
      }
      key("gearshape.fill", .settings)
      Button {
        desk.page = .activity
        desk.metric = 0
      } label: {
        Battery(monitor: desk.system)
      }.help("System activity")
    }.frame(width: 484)
  }

  var settings: some View {
    VStack(spacing: 12) {
      Text("Interfusion Companion").font(.title2.bold())
      Text("WWW SuperStudios  ·  Free and open source").foregroundStyle(Color.gold)
      HStack {
        Button("Open audio…") {
          desk.page = .home
          desk.media.choose()
        }
        Button(desk.media.spotify ? "Disconnect Spotify" : "Connect Spotify") {
          desk.page = .home
          if desk.media.spotify { desk.media.disconnect() } else { desk.media.connect() }
        }
        Button("Activity") { desk.page = .activity }
      }.buttonStyle(.bordered)
      HStack {
        Button(desk.pinned ? "Unpin" : "Keep open") { desk.togglePin() }
        Button("Close panel") { desk.close() }
        Button("Quit") { NSApp.terminate(nil) }
      }.buttonStyle(.bordered)
    }
  }
}

struct ShelfDrop: ViewModifier {
  @ObservedObject var desk: Desk
  func body(content: Content) -> some View {
    if desk.example {
      content
    } else {
      content.dropDestination(for: URL.self) { urls, _ in
        desk.shelve(urls)
      } isTargeted: { active in
        desk.dragging = active
        if active {
          desk.page = .shelf
          desk.reveal()
        } else {
          desk.unpin()
        }
      }
    }
  }
}

struct Wings: View {
  @ObservedObject var desk: Desk
  @ObservedObject var media: Media
  var body: some View {
    HStack {
      if let notice = desk.notice {
        Text(notice).font(.caption.bold()).foregroundStyle(Color.gold).frame(width: 74)
      } else if media.ready {
        Album(media: media).frame(width: 18, height: 18)
      } else {
        Emblem().frame(width: 24, height: 24).padding(.horizontal, -3)
      }
      Spacer()
      if desk.notice != nil {
        Image(systemName: "bell.fill").foregroundStyle(Color.gold).frame(width: 74)
      } else if desk.timer.since != nil {
        TimelineView(.periodic(from: .now, by: 1)) { clock in
          ZStack {
            Circle().stroke(.white.opacity(0.25), lineWidth: 2)
            Circle().trim(from: 0, to: max(0, 1 - desk.timer.read(clock.date) / desk.length))
              .stroke(Color.gold, lineWidth: 2).rotationEffect(.degrees(-90))
            Image(systemName: "timer").font(.system(size: 9))
          }.frame(width: 18, height: 18)
        }
      } else {
        Image(systemName: media.playing ? "pause.fill" : "play.fill")
          .font(.system(size: 8)).frame(width: 17, height: 17)
          .overlay(Circle().stroke(Color.gold.opacity(0.8)))
      }
    }.padding(.horizontal, 15)
  }
}
