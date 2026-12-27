import SwiftUI

struct AppIcon: View {
  var body: some View {
    ZStack {
      RoundedRectangle(cornerRadius: 200, style: .continuous).fill(
        .linearGradient(
          colors: [Color(red: 0.22, green: 0.17, blue: 0.09), .black], startPoint: .topLeading,
          endPoint: .bottomTrailing)
      )
      .overlay(
        RoundedRectangle(cornerRadius: 200, style: .continuous).stroke(
          Color.gold.opacity(0.5), lineWidth: 5))
      Emblem().padding(8)
    }.padding(94).frame(width: 1024, height: 1024)
  }
}

// A deterministic, offline rendering path. Never consult the user's files or services.
@MainActor enum Artwork {
  static func export(_ dir: URL) throws {
    try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    guard try FileManager.default.contentsOfDirectory(atPath: dir.path).isEmpty else {
      throw MediaProblem("Choose an empty artwork directory")
    }
    func save<V: View>(_ view: V, _ name: String, _ scale: CGFloat = 3) throws {
      let renderer = ImageRenderer(content: view)
      renderer.scale = scale
      guard let cg = renderer.cgImage,
        let data = NSBitmapImageRep(cgImage: cg).representation(using: .png, properties: [:])
      else { throw MediaProblem("Cannot render \(name)") }
      try data.write(to: dir.appendingPathComponent(name + ".png"), options: .atomic)
    }
    try save(AppIcon(), "icon", 1)
    let icons = dir.appendingPathComponent("Companion.iconset")
    try FileManager.default.createDirectory(at: icons, withIntermediateDirectories: false)
    for side in [16, 32, 128, 256, 512] {
      for factor in 1...2 {
        let suffix = factor == 1 ? "" : "@2x"
        try save(
          AppIcon(), "Companion.iconset/icon_\(side)x\(side)\(suffix)",
          CGFloat(side * factor) / 1024)
      }
    }
    let d = Desk()
    d.example = true
    d.planner.example = true
    d.weather.example = true
    func render(_ name: String, _ w: CGFloat = Island.size.width, _ h: CGFloat = Island.size.height)
      throws
    {
      try save(Island(desk: d).frame(width: w, height: h), name)
    }
    try render("idle", 260, 32)
    try render("welcome")
    try save(Cover().frame(width: 300, height: 200), "horizon")
    d.media.title = "Amber Horizon"
    d.media.artist = "Studio Sessions"
    d.media.duration = 226
    d.media.example = true
    d.media.counter = Counter(seconds: 50)
    d.system.battery = 82
    d.planner.day =
      Calendar.current.date(from: DateComponents(year: 2026, month: 6, day: 26, hour: 12)) ?? .now
    d.planner.events = [
      Meeting(title: "Design review", when: "11:00 AM"),
      Meeting(title: "Studio sync", when: "1:30 PM"),
    ]
    d.weather.city = "San Francisco"
    d.weather.forecast = Forecast(
      current: .init(time: 36000, temperature_2m: 17, apparent_temperature: 17, weather_code: 2),
      hourly: .init(
        time: [39600, 43200, 46800, 50400, 54000], temperature_2m: [18, 19, 20, 21, 21],
        weather_code: [2, 2, 1, 0, 0]), utc_offset_seconds: 0)
    let days = (12...26).map { "2026-06-\($0)" }
    d.usage.series[0] = UsageSeries(
      days: days,
      tokens: [344, 529, 430, 914, 723, 293, 516, 1093, 614, 885, 676, 480, 872, 1143, 707].map {
        $0 * 1000
      }, remaining: 72, reset: "Jun 26, noon")
    d.usage.series[1] = UsageSeries(
      days: days,
      tokens: [194, 300, 378, 698, 460, 552, 814, 410, 892, 996, 750, 788, 483, 530, 735].map {
        $0 * 1000
      }, remaining: nil, reset: nil)
    d.system.metrics = [
      Metric(title: "All cores", number: "24.0 %", rows: ["17.0 %", "7.0 %", "76.0 %"], level: 24),
      Metric(
        title: "Memory", number: "9.46 GB", rows: ["4.36 GB", "3.00 GB", "2.10 GB"], level: 59),
      Metric(title: "Power", number: "82%", rows: ["Charging", "Nominal", "Off"], level: 82),
      Metric(
        title: "Home volume free", number: "208 GB", rows: ["512 GB", "304 GB", "208 GB"], level: 41
      ),
      Metric(
        title: "Received + sent", number: "1.80 MB/s", rows: ["1.46 MB/s", "340 KB/s", "2.0 s"],
        level: 18),
    ]
    d.system.traces = [
      [21, 42, 32, 29, 41, 60, 54, 34, 28, 53, 39, 31, 24], [52, 55, 59],
      [79, 79, 80, 80, 80, 81, 81, 82], [42, 42, 41, 41, 41],
      [22, 61, 41, 41, 68, 91, 84, 43, 39, 80, 52, 39, 18],
    ]
    try render("compact", 260, 32)
    try render("home")
    d.media.illustrationPlaying = true
    try render("playing")
    d.media.illustrationPlaying = false
    for n in 1...11 {
      let t = Double(n) / 11
      try render(
        "open\(n)", 260 + 276 * (1 - pow(1 - t, 5)),
        32 + 184 * (1 - exp(-8 * t) * (cos(7 * t) + (8 / 7) * sin(7 * t))))
    }
    d.media.lyrics = [
      "A little light", "Spills across the hill", "Hold the morning still", "Let the shadows run",
      "Past the window sill", "Into amber air", "One more breath", "And we are there", "",
    ].enumerated().map { Cue(time: 50 + Double($0.offset) * 2, text: $0.element) }
    d.media.illustrationPlaying = true
    d.page = .lyrics
    for n in 0...7 {
      d.media.counter = Counter(seconds: 50 + Double(n) * 2)
      try render("lyrics\(n)")
    }
    d.media.illustrationPlaying = false
    d.page = .home
    try render("paused")
    for page in [Page.weather, .timer, .stopwatch, .shelf, .agents, .activity, .settings] {
      d.page = page
      try render(page.rawValue)
    }
    d.page = .agents
    d.provider = 1
    try render("claude")
    d.page = .activity
    for i in 1...4 {
      d.metric = i
      try render("activity\(i)")
    }
    d.page = .timer
    d.timer = Counter(seconds: 1)
    try render("countdown")
    d.page = .stopwatch
    d.watch = Counter(seconds: 0.85)
    try render("running")
    d.watch = Counter(seconds: 2.38)
    d.laps = [2.38, 1.09]
    try render("laps")
    d.page = .shelf
    d.dragging = true
    try render("drop")
    d.dragging = false
    d.files = [URL(fileURLWithPath: "Horizon.png")]
    try render("file")
    d.notice = "Charging"
    try render("charging", 380, 32)
    d.notice = "Time’s up"
    try render("alarm", 380, 32)
  }
}
