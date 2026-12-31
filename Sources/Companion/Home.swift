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
  static let gold = Color(red: 0.918, green: 0.686, blue: 0.251)
  static let ink = Color(red: 0.031, green: 0.024, blue: 0.016)
}

/// The WWW SuperStudios trident, centered in a square with room around it.
struct Emblem: View {
  static let trident = Path { p in
    p.move(to: CGPoint(x: 360, y: 93.5))
    p.addCurve(
      to: CGPoint(x: 378.3, y: 175.5), control1: CGPoint(x: 368.4, y: 121.1),
      control2: CGPoint(x: 373.2, y: 148.6))
    p.addCurve(
      to: CGPoint(x: 402.7, y: 315.5), control1: CGPoint(x: 387, y: 222),
      control2: CGPoint(x: 396.1, y: 268.5))
    p.addCurve(
      to: CGPoint(x: 409.2, y: 364.5), control1: CGPoint(x: 405, y: 331.8),
      control2: CGPoint(x: 407.2, y: 348.1))
    p.addCurve(
      to: CGPoint(x: 412, y: 391.5), control1: CGPoint(x: 410.3, y: 373.2),
      control2: CGPoint(x: 412.6, y: 382.7))
    p.addCurve(
      to: CGPoint(x: 401.3, y: 412.5), control1: CGPoint(x: 411.5, y: 399.2),
      control2: CGPoint(x: 404.6, y: 405.7))
    p.addCurve(
      to: CGPoint(x: 409.5, y: 495.7), control1: CGPoint(x: 388.9, y: 438.1),
      control2: CGPoint(x: 386.6, y: 475))
    p.addCurve(
      to: CGPoint(x: 454.5, y: 506.6), control1: CGPoint(x: 421.6, y: 506.7),
      control2: CGPoint(x: 438.9, y: 509.4))
    p.addCurve(
      to: CGPoint(x: 494.3, y: 481.5), control1: CGPoint(x: 470.5, y: 503.7),
      control2: CGPoint(x: 484.3, y: 494))
    p.addCurve(
      to: CGPoint(x: 464.1, y: 287.5), control1: CGPoint(x: 541.1, y: 422.9),
      control2: CGPoint(x: 471.7, y: 348.9))
    p.addCurve(
      to: CGPoint(x: 491.8, y: 186.5), control1: CGPoint(x: 459.6, y: 251.6),
      control2: CGPoint(x: 470, y: 215.1))
    p.addCurve(
      to: CGPoint(x: 560.9, y: 136.8), control1: CGPoint(x: 508.5, y: 164.6),
      control2: CGPoint(x: 533.1, y: 145.7))
    p.addCurve(
      to: CGPoint(x: 545.2, y: 158.5), control1: CGPoint(x: 555.7, y: 145.1),
      control2: CGPoint(x: 549.8, y: 151.7))
    p.addCurve(
      to: CGPoint(x: 517, y: 236.5), control1: CGPoint(x: 529.6, y: 181.3),
      control2: CGPoint(x: 518.5, y: 208.7))
    p.addCurve(
      to: CGPoint(x: 573, y: 498.5), control1: CGPoint(x: 511.9, y: 332.5),
      control2: CGPoint(x: 616.8, y: 398.3))
    p.addCurve(
      to: CGPoint(x: 522.5, y: 557.6), control1: CGPoint(x: 562.4, y: 522.7),
      control2: CGPoint(x: 544.9, y: 543.4))
    p.addCurve(
      to: CGPoint(x: 447.5, y: 578.3), control1: CGPoint(x: 500.3, y: 571.7),
      control2: CGPoint(x: 473.6, y: 577.7))
    p.addCurve(
      to: CGPoint(x: 404.5, y: 583), control1: CGPoint(x: 434.9, y: 578.5),
      control2: CGPoint(x: 418, y: 577.6))
    p.addLine(to: CGPoint(x: 404, y: 617.9))
    p.addLine(to: CGPoint(x: 316, y: 617.9))
    p.addLine(to: CGPoint(x: 315.5, y: 583))
    p.addCurve(
      to: CGPoint(x: 272.5, y: 578.3), control1: CGPoint(x: 302, y: 577.6),
      control2: CGPoint(x: 285.1, y: 578.5))
    p.addCurve(
      to: CGPoint(x: 197.5, y: 557.6), control1: CGPoint(x: 246.4, y: 577.7),
      control2: CGPoint(x: 219.7, y: 571.7))
    p.addCurve(
      to: CGPoint(x: 147, y: 498.5), control1: CGPoint(x: 175.1, y: 543.4),
      control2: CGPoint(x: 157.6, y: 522.7))
    p.addCurve(
      to: CGPoint(x: 203, y: 236.5), control1: CGPoint(x: 103.2, y: 398.3),
      control2: CGPoint(x: 208.1, y: 332.5))
    p.addCurve(
      to: CGPoint(x: 174.8, y: 158.5), control1: CGPoint(x: 201.5, y: 208.7),
      control2: CGPoint(x: 190.4, y: 181.3))
    p.addCurve(
      to: CGPoint(x: 159.1, y: 136.8), control1: CGPoint(x: 170.2, y: 151.7),
      control2: CGPoint(x: 164.3, y: 145.1))
    p.addCurve(
      to: CGPoint(x: 228.2, y: 186.5), control1: CGPoint(x: 186.9, y: 145.7),
      control2: CGPoint(x: 211.5, y: 164.6))
    p.addCurve(
      to: CGPoint(x: 255.9, y: 287.5), control1: CGPoint(x: 250, y: 215.1),
      control2: CGPoint(x: 260.4, y: 251.6))
    p.addCurve(
      to: CGPoint(x: 225.7, y: 481.5), control1: CGPoint(x: 248.3, y: 348.9),
      control2: CGPoint(x: 178.9, y: 422.9))
    p.addCurve(
      to: CGPoint(x: 265.5, y: 506.6), control1: CGPoint(x: 235.7, y: 494),
      control2: CGPoint(x: 249.5, y: 503.7))
    p.addCurve(
      to: CGPoint(x: 310.5, y: 495.7), control1: CGPoint(x: 281.1, y: 509.4),
      control2: CGPoint(x: 298.4, y: 506.7))
    p.addCurve(
      to: CGPoint(x: 318.7, y: 412.5), control1: CGPoint(x: 333.4, y: 475),
      control2: CGPoint(x: 331.1, y: 438.1))
    p.addCurve(
      to: CGPoint(x: 308, y: 391.5), control1: CGPoint(x: 315.4, y: 405.7),
      control2: CGPoint(x: 308.5, y: 399.2))
    p.addCurve(
      to: CGPoint(x: 310.8, y: 364.5), control1: CGPoint(x: 307.4, y: 382.7),
      control2: CGPoint(x: 309.7, y: 373.2))
    p.addCurve(
      to: CGPoint(x: 317.3, y: 315.5), control1: CGPoint(x: 312.8, y: 348.1),
      control2: CGPoint(x: 315, y: 331.8))
    p.addCurve(
      to: CGPoint(x: 341.7, y: 175.5), control1: CGPoint(x: 323.9, y: 268.5),
      control2: CGPoint(x: 333, y: 222))
    p.addCurve(
      to: CGPoint(x: 360, y: 93.5), control1: CGPoint(x: 346.8, y: 148.6),
      control2: CGPoint(x: 351.6, y: 121.1))
    p.closeSubpath()
  }
  var body: some View {
    Canvas { g, s in
      let ink = Self.trident.boundingRect
      let u = min(s.width, s.height) * 0.8 / ink.height
      g.translateBy(x: s.width / 2 - ink.midX * u, y: s.height / 2 - ink.midY * u)
      g.scaleBy(x: u, y: u)
      g.fill(
        Self.trident,
        with: .linearGradient(
          Gradient(stops: [
            .init(color: Color(red: 1, green: 0.992, blue: 0.941), location: 0),
            .init(color: Color(red: 1, green: 0.941, blue: 0.69), location: 0.2),
            .init(color: Color(red: 1, green: 0.796, blue: 0.31), location: 0.45),
            .init(color: Color(red: 0.914, green: 0.627, blue: 0.141), location: 0.75),
            .init(color: Color(red: 0.788, green: 0.541, blue: 0.165), location: 0.95),
          ]), startPoint: CGPoint(x: 0, y: ink.minY), endPoint: CGPoint(x: 0, y: ink.maxY)))
    }.accessibilityHidden(true)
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
