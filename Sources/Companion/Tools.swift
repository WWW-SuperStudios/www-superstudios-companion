import SwiftUI

struct ClockFace: View {
  @ObservedObject var desk: Desk
  @State private var dialStart: Double?
  var watch: Bool { desk.page == .stopwatch }
  var clock: Counter { watch ? desk.watch : desk.timer }
  var tint: Color { watch ? .cyan : .init(red: 0.79, green: 0.65, blue: 1) }
  var body: some View {
    TimelineView(.periodic(from: .now, by: watch ? 0.05 : 0.25)) { tick in
      let time = clock.read(tick.date)
      let done = !watch && time >= desk.length
      ZStack(alignment: .trailing) {
        Canvas { g, s in
          let c = CGPoint(x: 148, y: s.height / 2)
          var ring = Path()
          ring.addArc(
            center: c, radius: 108, startAngle: .degrees(130), endAngle: .degrees(230),
            clockwise: false)
          g.stroke(ring, with: .color(tint.opacity(watch ? 0.28 : 0.96)), lineWidth: 20)
          for n in -16...16 {
            let a = Double(n) * 0.054
            var p = Path()
            for r in [94.0, n % 3 == 0 ? 81 : 88] {
              let pt = CGPoint(x: c.x - r * cos(a), y: c.y + r * sin(a))
              if r == 94 { p.move(to: pt) } else { p.addLine(to: pt) }
            }
            g.stroke(p, with: .color(.white.opacity(n == 0 ? 1 : 0.34)), lineWidth: 1)
          }
        }.mask(
          LinearGradient(
            colors: [.clear, .white, .white, .white, .clear], startPoint: .top, endPoint: .bottom))
        if !watch && time == 0 && clock.since == nil {
          Color.clear.frame(width: 78, height: 164).contentShape(Rectangle())
            .gesture(
              DragGesture(minimumDistance: 1).onChanged { drag in
                if dialStart == nil { dialStart = desk.length }
                desk.length = min(
                  5940,
                  max(60, (dialStart ?? desk.length) - 60 * (drag.translation.height / 5).rounded())
                )
              }.onEnded { _ in dialStart = nil }
            )
            .help("Drag up or down to set minutes").offset(x: -150)
        }
        VStack(spacing: 10) {
          HStack {
            ForEach([Page.timer, .stopwatch], id: \.self) { page in
              Button(page.rawValue.capitalized) { desk.page = page }
                .padding(.bottom, 4).foregroundStyle(page == desk.page ? .white : .gray)
                .overlay(alignment: .bottom) {
                  if page == desk.page { Capsule().fill(tint).frame(height: 2) }
                }
            }
          }
          if !watch && time == 0 && clock.since == nil {
            HStack {
              Button {
                desk.length = max(60, desk.length - 60)
              } label: {
                Image(systemName: "minus.circle.fill")
              }
              if desk.example {
                Text("Minutes")
              } else {
                Menu("Minutes") {
                  ForEach([1, 3, 5, 10, 15, 20, 25, 30, 45, 60, 90], id: \.self) { n in
                    Button("\(n) min") { desk.length = Double(60 * n) }
                  }
                }.menuStyle(.borderlessButton).fixedSize()
              }
              Button {
                desk.length = min(5940, desk.length + 60)
              } label: {
                Image(systemName: "plus.circle.fill")
              }
            }.foregroundStyle(tint)
          } else {
            Text(watch ? "Elapsed" : done ? "Time’s up" : "Remaining").foregroundStyle(tint)
          }
          Text(
            Counter.label(watch ? time : ceil(desk.length - time))
              + (watch ? String(format: ".%02d", Int(time * 100) % 100) : "")
          ).font(.system(size: watch ? 25 : 31, weight: .medium)).monospacedDigit()
            .frame(width: 142, height: 42).background(.white.opacity(0.11), in: Capsule())
          HStack {
            Button {
              if watch {
                desk.watch = Counter()
                desk.laps = []
              } else {
                desk.updateTimer(reset: true)
              }
            } label: {
              Image(systemName: "arrow.counterclockwise").tile(32)
            }
            Button {
              if watch { desk.watch.toggle() } else { desk.updateTimer() }
            } label: {
              let running = (clock.since != nil || (desk.example && time > 0)) && !done
              HStack {
                Image(systemName: running ? "pause.fill" : "play.fill")
                if watch { Text(running ? "Pause" : "Start") }
              }.foregroundStyle(.black).frame(width: watch ? 92 : 40, height: 36).background(
                tint, in: Capsule())
            }
            if !watch {
              Button {
                desk.page = .home
              } label: {
                Image(systemName: "xmark").tile(32)
              }
            }
          }
        }.frame(width: 148)
      }.frame(width: 234)
    }
  }
}
struct LapList: View {
  @ObservedObject var desk: Desk
  var body: some View {
    VStack {
      Mirror(desk: desk)
      Button {
        desk.laps.insert(desk.watch.read(), at: 0)
      } label: {
        Label("Mark lap", systemImage: "flag.checkered")
      }.disabled(desk.watch.since == nil)
      ForEach(Array(desk.laps.prefix(3).enumerated()), id: \.offset) { i, t in
        HStack {
          Text("Lap \(desk.laps.count-i)")
          Spacer()
          let split = t - (i + 1 < desk.laps.count ? desk.laps[i + 1] : 0)
          Text(Counter.label(split) + String(format: ".%02d", Int(split * 100) % 100))
            .monospacedDigit()
        }
      }
    }.card(.cyan)
  }
}
struct Shelf: View {
  @ObservedObject var desk: Desk
  var target: Bool { desk.dragging }
  var body: some View {
    VStack {
      HStack {
        Text("File Shelf").font(.system(size: 16, weight: .semibold))
        Text("\(desk.files.count)").foregroundStyle(.secondary)
        Spacer()
        if !desk.files.isEmpty { ShareLink(items: desk.files).buttonStyle(.bordered) }
        Button {
          let picker = NSOpenPanel()
          picker.allowsMultipleSelection = true
          picker.canChooseDirectories = true
          desk.media.keepOpen = true
          if picker.runModal() == .OK { _ = desk.shelve(picker.urls) }
          desk.media.keepOpen = false
          desk.unpin()
        } label: {
          Image(systemName: "plus").foregroundStyle(.black).tile(30, .white)
        }
      }
      Divider()
      ZStack {
        if desk.example && !desk.files.isEmpty {
          VStack {
            Cover().frame(width: 68, height: 50)
            Text("Horizon.png").font(.caption)
          }.frame(maxWidth: .infinity, alignment: .leading).padding()
        } else if desk.files.isEmpty || target {
          Label(
            target ? "Release to keep here" : "Drop files here", systemImage: "tray.and.arrow.down"
          ).font(.headline)
        } else {
          ScrollView(.horizontal) {
            HStack {
              ForEach(desk.files, id: \.self) { url in
                VStack {
                  Image(nsImage: NSWorkspace.shared.icon(forFile: url.path)).resizable().frame(
                    width: 40, height: 40)
                  Text(url.lastPathComponent).font(.caption).truncationMode(.middle)
                }.frame(width: 90, height: 82).background(
                  .white.opacity(0.05), in: RoundedRectangle(cornerRadius: 14)
                )
                .onDrag { NSItemProvider(object: url as NSURL) }
                .contextMenu { Button("Remove from shelf") { desk.files.removeAll { $0 == url } } }
              }
            }.padding(8)
          }
        }
      }.frame(maxWidth: .infinity, maxHeight: .infinity).background(
        .white.opacity(target ? 0.18 : 0.065), in: RoundedRectangle(cornerRadius: 18))
    }
  }
}
