import SwiftUI

struct Agents: View {
  @ObservedObject var desk: Desk
  @State private var hover: Int?
  var second: Bool { desk.provider == 1 }
  var accent: Color { second ? .orange : .cyan }
  @ObservedObject var usage: Usage
  var body: some View {
    VStack(spacing: 10) {
      HStack {
        HStack(spacing: 2) {
          ForEach(0..<2) { i in
            Button {
              desk.provider = i
              hover = nil
            } label: {
              HStack {
                Image(systemName: i == 0 ? "hexagon" : "sun.max.fill").foregroundStyle(
                  i == 0 ? .white : .orange
                )
                .background(.black, in: RoundedRectangle(cornerRadius: 4))
                Text(i == 0 ? "Codex" : "Claude Code").font(.system(size: 14, weight: .semibold))
              }.frame(width: i == 0 ? 94 : 124, height: 30)
                .background(desk.provider == i ? .white.opacity(0.16) : .clear, in: Capsule())
            }
          }
        }.padding(3).background(.white.opacity(0.075), in: Capsule())
        Spacer()
        Button {
          hover = nil
          usage.choose(desk)
        } label: {
          Label(usage.busy ? "Reading…" : "Import JSONL", systemImage: "arrow.down.doc")
            .foregroundStyle(accent)
        }.disabled(usage.busy)
      }
      if let error = usage.error {
        Text(error).lineLimit(3).foregroundStyle(.orange)
        Button("Dismiss") { usage.error = nil }
      } else if let series = usage.series[desk.provider] {
        chart(series)
      } else {
        VStack(spacing: 7) {
          Image(systemName: "chart.bar.xaxis").foregroundStyle(accent).font(.title2)
          Text("See your daily tokens").font(.headline)
          Text("Choose local session files. Only totals stay in memory.").foregroundStyle(
            .secondary)
        }.card(accent)
      }
    }.padding(.bottom, 2)
  }
  func chart(_ series: UsageSeries) -> some View {
    let count = series.days.count
    let index = min(count - 1, hover ?? count - 1)
    let values = series.tokens.map {
      Int(90 * Double($0) / Double(max(1, series.tokens.max() ?? 1)))
    }
    return HStack(spacing: 14) {
      VStack(alignment: .leading, spacing: 7) {
        if let left = series.remaining {
          Text("5h at import")
          Text("\(left)% left").font(.system(size: 24, weight: .medium))
          Capsule().fill(.white.opacity(0.15)).frame(width: 125, height: 5).overlay(
            alignment: .leading
          ) {
            Capsule().fill(accent).frame(width: 1.25 * Double(left))
          }
          if let reset = series.reset { Text("Reset \(reset)").font(.caption).lineLimit(2) }
        } else {
          Text("Total tokens")
          Text(series.tokens.reduce(0, +), format: .number.notation(.compactName)).font(
            .system(size: 25, weight: .medium))
          Text("\(count) active days").foregroundStyle(.secondary)
        }
        Spacer(minLength: 0)
        Text(desk.example ? "Example data" : "Imported locally").font(.caption).foregroundStyle(
          Color.gold)
      }.frame(width: 128)
      Divider()
      VStack(alignment: .leading, spacing: 6) {
        HStack {
          Text(series.days[index]).foregroundStyle(.secondary)
          Text(series.tokens[index], format: .number).monospacedDigit()
          Text("tokens").foregroundStyle(.secondary)
        }.font(.system(size: 12))
        GeometryReader { proxy in
          ZStack(alignment: .bottomLeading) {
            GridLines()
            if second && count > 1 {
              Spark(values: values, color: .cyan, rainbow: true)
              Circle().fill(.white).frame(width: 6, height: 6)
                .position(
                  x: proxy.size.width * Double(index) / Double(count - 1),
                  y: proxy.size.height * (1 - Double(values[index]) / 100))
            } else {
              HStack(spacing: 0) {
                ForEach(0..<count, id: \.self) { i in
                  RoundedRectangle(cornerRadius: 2).fill(
                    LinearGradient(
                      colors: [i == index ? accent : .blue.opacity(0.8), .blue.opacity(0.35)],
                      startPoint: .top, endPoint: .bottom)
                  )
                  .frame(height: proxy.size.height * Double(values[i]) / 100)
                  .padding(.horizontal, 3).frame(maxHeight: .infinity, alignment: .bottom)
                  .background(i == index ? .white.opacity(0.1) : .clear)
                }
              }
            }
          }.contentShape(Rectangle()).onContinuousHover { phase in
            if case .active(let p) = phase {
              hover = min(count - 1, max(0, Int(p.x * CGFloat(count) / max(1, proxy.size.width))))
            }
          }
        }
        HStack {
          Text(series.days[0])
          Spacer()
          Text(series.days[count - 1])
        }.font(.caption2).foregroundStyle(.secondary)
      }
    }
  }
}

struct GridLines: View {
  var body: some View {
    Canvas { g, s in
      for y in [0, s.height / 2, s.height] {
        var p = Path()
        p.move(to: CGPoint(x: 0, y: y))
        p.addLine(to: CGPoint(x: s.width, y: y))
        g.stroke(
          p, with: .color(.white.opacity(0.13)), style: StrokeStyle(lineWidth: 0.6, dash: [3, 3]))
      }
    }
  }
}

struct Spark: View {
  let values: [Int]
  let color: Color
  var rainbow = false
  var body: some View {
    Canvas { g, s in
      var path = Path()
      let step = s.width / CGFloat(values.count - 1)
      var last = CGPoint.zero
      for (i, v) in values.enumerated() {
        let p = CGPoint(x: CGFloat(i) * step, y: s.height * (1 - CGFloat(v) / 100))
        if i == 0 {
          path.move(to: p)
        } else {
          let x = p.x - step / 2
          path.addCurve(to: p, control1: CGPoint(x: x, y: last.y), control2: CGPoint(x: x, y: p.y))
        }
        last = p
      }
      let colors: [Color] =
        rainbow ? [.orange, .yellow, .mint, .cyan, .indigo, .pink] : [color, color]
      g.stroke(
        path,
        with: .linearGradient(
          Gradient(colors: colors), startPoint: .zero, endPoint: CGPoint(x: s.width, y: 0)),
        lineWidth: 2)
      path.addLine(to: CGPoint(x: s.width, y: s.height))
      path.addLine(to: CGPoint(x: 0, y: s.height))
      g.fill(
        path,
        with: .linearGradient(
          Gradient(colors: [color.opacity(0.45), .clear]), startPoint: .zero,
          endPoint: CGPoint(x: 0, y: s.height)))
    }
  }
}

struct Activity: View {
  @ObservedObject var desk: Desk
  var i: Int { desk.metric }
  var tint: Color { [.mint, .purple, Color(red: 0.76, green: 0.9, blue: 0.34), .orange, .cyan][i] }
  let titles = ["CPU", "Memory", "Energy", "Disk", "Network"]
  @ObservedObject var monitor: Monitor
  let rows = [
    ["User", "System", "Idle"], ["Active", "Wired", "Compressed"],
    ["Source", "Thermal", "Low Power"], ["Total", "Used", "Available"],
    ["Received", "Sent", "Interval"],
  ]
  var body: some View {
    VStack(spacing: 8) {
      HStack(spacing: 5) {
        HStack(spacing: 2) {
          ForEach(0..<5) { n in
            Button {
              desk.metric = n
            } label: {
              Label(
                titles[n],
                systemImage: ["cpu", "memorychip", "bolt.fill", "externaldrive.fill", "globe"][n]
              )
              .font(.system(size: 12, weight: .semibold)).fixedSize().padding(.horizontal, 9).frame(
                height: 26
              )
              .foregroundStyle(i == n ? tint : .white.opacity(0.72))
              .background(i == n ? tint.opacity(0.16) : .clear, in: Capsule())
            }
          }
        }.padding(2).background(.white.opacity(0.045), in: Capsule())
        Spacer(minLength: 0)
        Button {
          desk.togglePin()
        } label: {
          Image(systemName: desk.pinned ? "pin.fill" : "pin").tile()
        }
        Button {
          desk.page = .home
        } label: {
          Image(systemName: "xmark").tile()
        }
      }
      if let error = monitor.error {
        Text(error).foregroundStyle(.orange).lineLimit(3)
      } else if monitor.metrics.indices.contains(i) {
        let metric = monitor.metrics[i]
        HStack(spacing: 12) {
          VStack(alignment: .leading, spacing: 6) {
            HStack {
              Text(metric.title)
              Spacer()
              Text(desk.example ? "Example" : "Now").foregroundStyle(tint)
            }.font(.system(size: 11))
            Text(metric.number).font(.system(size: 25, weight: .medium))
            if i == 1 {
              Grid(horizontalSpacing: 2, verticalSpacing: 2) {
                ForEach(0..<5) { y in
                  GridRow {
                    ForEach(0..<20) { x in
                      let n = 5 * x + y
                      RoundedRectangle(cornerRadius: 1.5).fill(
                        n < metric.level ? tint : .white.opacity(0.08))
                    }
                  }
                }
              }
            } else {
              ZStack {
                GridLines()
                let values = monitor.traces[i]
                if values.count > 1 {
                  Spark(values: values, color: tint)
                } else {
                  Text("Sampling…").font(.caption)
                }
              }
            }
          }.card(tint)
          VStack(spacing: 3) {
            HStack {
              Text(["CPU time", "Memory", "Energy", "Volume", "Traffic"][i])
              Spacer()
              Text("Local").foregroundStyle(.secondary).font(.system(size: 11))
            }.padding(.bottom, 4)
            ForEach(0..<3) { n in
              HStack {
                Image(systemName: ["circle.fill", "circle.lefthalf.filled", "circle"][n])
                  .foregroundStyle(tint)
                Text(rows[i][n])
                Spacer()
                Text(metric.rows[n]).foregroundStyle(tint)
              }.font(.system(size: 12)).padding(.horizontal, 7).frame(maxHeight: .infinity)
                .background(
                  tint.opacity(0.12 - Double(n) * 0.035), in: RoundedRectangle(cornerRadius: 7))
            }
          }.card(tint)
        }
      } else {
        Text("Sampling…")
      }
    }.task {
      guard !desk.example else { return }
      while !Task.isCancelled {
        monitor.sample()
        do { try await Task.sleep(for: .seconds(2)) } catch { return }
      }
    }
  }
}
extension View {
  func card(_ color: Color) -> some View {
    padding(10).frame(maxWidth: .infinity, maxHeight: .infinity)
      .background(
        LinearGradient(
          colors: [Color(white: 0.075), color.opacity(0.12)], startPoint: .top,
          endPoint: .bottomTrailing), in: RoundedRectangle(cornerRadius: 20)
      )
      .overlay(RoundedRectangle(cornerRadius: 20).stroke(.white.opacity(0.11)))
  }
}
