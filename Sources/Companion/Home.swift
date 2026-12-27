import SwiftUI

struct Cover: View {
  var body: some View {
    Canvas { g, s in
      let w = s.width
      let h = s.height
      g.fill(
        Path(CGRect(origin: .zero, size: s)),
        with: .radialGradient(
          Gradient(colors: [.white, .yellow, .orange, .brown, .black]),
          center: CGPoint(x: w * 0.42, y: h * 0.42),
          startRadius: 0, endRadius: w * 0.64))
      for j in 0..<6 {
        var p = Path()
        p.move(to: CGPoint(x: 0, y: h))
        for i in 0...100 {
          let x = Double(i) / 100
          let y =
            0.53 + Double(j) * 0.078 + 0.085 * sin(11 * x + Double(j)) + 0.03 * cos(x * 32) + 0.015
            * sin(x * 97)
          p.addLine(to: CGPoint(x: w * x, y: h * y))
        }
        p.addLine(to: CGPoint(x: w, y: h))
        g.fill(p, with: .color(.black.opacity(0.4)))
      }
    }.clipShape(RoundedRectangle(cornerRadius: 4))
  }
}

extension Color {
  static let gold = Color(red: 1, green: 0.77, blue: 0.36)
}

struct Emblem: View {
  var body: some View {
    Canvas { g, s in
      let u = min(s.width, s.height) / 100
      g.scaleBy(x: u, y: u)
      let gold = GraphicsContext.Shading.linearGradient(
        Gradient(colors: [
          Color(red: 1, green: 0.91, blue: 0.66), .gold, Color(red: 0.78, green: 0.42, blue: 0.05),
        ]), startPoint: CGPoint(x: 20, y: 0), endPoint: CGPoint(x: 75, y: 100))
      var loop = Path()
      loop.move(to: CGPoint(x: 66, y: 47))
      loop.addCurve(
        to: CGPoint(x: 69, y: 19), control1: CGPoint(x: 49, y: 38), control2: CGPoint(x: 76, y: 32))
      loop.addCurve(
        to: CGPoint(x: 31, y: 19), control1: CGPoint(x: 64, y: 10), control2: CGPoint(x: 36, y: 10))
      loop.addCurve(
        to: CGPoint(x: 68, y: 81), control1: CGPoint(x: 24, y: 31), control2: CGPoint(x: 76, y: 70))
      loop.addCurve(
        to: CGPoint(x: 31, y: 81), control1: CGPoint(x: 62, y: 90), control2: CGPoint(x: 36, y: 90))
      loop.addCurve(
        to: CGPoint(x: 34, y: 53), control1: CGPoint(x: 24, y: 68), control2: CGPoint(x: 51, y: 62))
      g.stroke(loop, with: gold, style: StrokeStyle(lineWidth: 10, lineCap: .round))
      g.stroke(
        loop, with: .color(.white.opacity(0.55)),
        style: StrokeStyle(lineWidth: 1.6, lineCap: .round))
    }
  }
}

struct Album: View {
  @ObservedObject var media: Media
  var body: some View {
    ZStack {
      if let art = media.artwork {
        Image(nsImage: art).resizable().scaledToFill()
      } else if media.ready {
        Cover()
      } else {
        LinearGradient(
          colors: [.gold.opacity(0.23), .black], startPoint: .topLeading, endPoint: .bottomTrailing)
        Emblem()
      }
    }.clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
  }
}

struct Player: View {
  @ObservedObject var desk: Desk
  @ObservedObject var media: Media
  @State private var scrub: Double?
  var lyrics: Bool { desk.page == .lyrics }
  var body: some View {
    VStack(spacing: 7) {
      HStack(spacing: 10) {
        Button {
          media.choose()
        } label: {
          Album(media: media).frame(width: 68, height: 68)
        }.help("Choose local audio")
        VStack(alignment: .leading, spacing: 4) {
          HStack {
            if lyrics {
              Button {
                desk.page = .home
              } label: {
                Label("Back", systemImage: "chevron.left").font(.caption.bold())
              }
            } else {
              Button {
                media.choose()
              } label: {
                Image(systemName: "folder.fill").foregroundStyle(Color.gold).tile(23)
              }.help("Choose audio")
              Spacer()
              Button {
                if media.spotify { media.disconnect() } else { media.connect() }
              } label: {
                Image(systemName: "waveform.circle.fill").foregroundStyle(.green).font(
                  .system(size: 19))
              }.help(media.spotify ? "Disconnect Spotify" : "Connect Spotify")
              Spacer()
              Button {
                desk.page = .lyrics
              } label: {
                Image(systemName: "quote.bubble.fill").tile(23)
              }.help("Synced lyrics")
            }
          }.frame(height: 24)
          Text(media.title).font(.system(size: 14, weight: .semibold)).help(media.title)
          if let error = media.problem {
            Text(error).foregroundStyle(.orange).font(.caption).help(error)
          } else {
            Text(media.artist).foregroundStyle(.secondary).font(.system(size: 12))
          }
        }
      }.frame(height: 68)
      TimelineView(.periodic(from: .now, by: 0.25)) { clock in
        let t = scrub ?? media.position(clock.date)
        let d = media.duration
        VStack(spacing: 0) {
          HStack {
            Text(Counter.label(t))
            Spacer()
            if media.example {
              Text("EXAMPLE").tracking(1).font(.system(size: 9, weight: .bold)).foregroundStyle(
                Color.gold)
            } else if media.spotify {
              Text("Spotify").foregroundStyle(.green)
            } else if !media.ready {
              Button("Connect Spotify") { media.connect() }.foregroundStyle(.green)
            }
            Spacer()
            Text("−" + Counter.label(d - t))
          }.font(.system(size: 11)).monospacedDigit()
          GeometryReader { geo in
            Capsule().fill(.white.opacity(0.18)).overlay(alignment: .leading) {
              Capsule().fill(Color.gold).frame(width: geo.size.width * t / max(1, d))
            }.frame(height: 3).frame(height: 14).contentShape(Rectangle())
              .gesture(
                DragGesture(minimumDistance: 0).onChanged { e in
                  scrub = min(d, max(0, e.location.x / max(1, geo.size.width) * d))
                }.onEnded { _ in
                  if let scrub { media.seek(scrub) }
                  scrub = nil
                }
              )
              .allowsHitTesting(media.ready)
          }.frame(height: 14)
        }
      }
      HStack(spacing: 12) {
        transport(false)
        Button {
          media.toggle()
        } label: {
          Image(systemName: media.playing ? "pause.fill" : "play.fill").tile(
            38, .white.opacity(0.08)
          ).overlay(Circle().stroke(.white.opacity(0.1)))
        }.help(media.ready ? "Play or pause" : "Choose audio")
        transport(true)
      }
    }.frame(width: 222).padding(.horizontal, 2)
  }
  func transport(_ next: Bool) -> some View {
    Button {
      media.skip(next)
    } label: {
      Image(
        systemName: media.spotify || media.example
          ? (next ? "forward.fill" : "backward.fill") : (next ? "goforward.15" : "gobackward.15")
      ).tile(30, .white.opacity(0.045))
    }.disabled(!media.ready).opacity(media.ready ? 1 : 0.45)
      .help(media.spotify ? (next ? "Next track" : "Previous track") : "Skip 15 seconds")
  }
}

struct Lines: View {
  @ObservedObject var media: Media
  var body: some View {
    VStack(alignment: .leading, spacing: 5) {
      if media.lyrics.isEmpty {
        Image(systemName: "quote.bubble.fill").font(.title2).foregroundStyle(Color.gold)
        Text("Follow each line").font(.headline)
        Text(media.ready ? "Choose a timed LRC file for this track." : "Open a track first.")
          .lineLimit(2).foregroundStyle(.secondary)
      } else {
        TimelineView(.periodic(from: .now, by: 0.1)) { clock in
          let time = media.position(clock.date)
          let i = media.lyrics.lastIndex(where: { $0.time <= time }) ?? -1
          VStack(alignment: .leading, spacing: 4) {
            ForEach(-1...1, id: \.self) { n in
              let cue = media.lyrics.indices.contains(i + n) ? media.lyrics[i + n] : nil
              Button {
                if let cue { media.seek(cue.time) }
              } label: {
                Text(cue?.text ?? " ").font(.system(size: n == 0 ? 19 : 15, weight: .semibold))
                  .lineLimit(2).minimumScaleFactor(0.75)
                  .foregroundStyle(n == 0 ? .white : .white.opacity(0.44)).frame(
                    maxWidth: .infinity, minHeight: n == 0 ? 48 : 28, alignment: .leading)
              }.id(cue?.id).transition(.opacity)
            }
          }.animation(.easeInOut(duration: 0.22), value: i)
        }
      }
      if media.ready {
        Button("Open .lrc…") { media.choose(lyricsOnly: true) }.font(.caption).foregroundStyle(
          Color.gold)
      }
    }.padding(10).frame(width: 238, height: 164, alignment: .leading)
  }
}
