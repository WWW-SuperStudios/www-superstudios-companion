import EventKit
import SwiftUI

struct Meeting: Identifiable {
  let id = UUID()
  let title: String
  let when: String
}

@MainActor final class Planner: ObservableObject {
  var example = false
  @Published var day = Date() { didSet { reload() } }
  @Published var events: [Meeting] = []
  @Published var connected = false
  @Published var message: String?
  private let store = EKEventStore()
  func connect() async {
    do {
      guard try await store.requestFullAccessToEvents() else {
        message = "Allow Calendar in System Settings"
        return
      }
      connected = true
      reload()
    } catch {
      NSLog("Calendar: %@", error.localizedDescription)
      message = error.localizedDescription
    }
  }
  func reload() {
    guard connected else { return }
    events = []
    guard EKEventStore.authorizationStatus(for: .event) == .fullAccess else {
      connected = false
      message = "Calendar permission changed"
      return
    }
    guard let range = Calendar.current.dateInterval(of: .day, for: day) else {
      message = "Date unavailable"
      return
    }
    let predicate = store.predicateForEvents(withStart: range.start, end: range.end, calendars: nil)
    let now = Date()
    let list = store.events(matching: predicate).sorted { $0.startDate < $1.startDate }
    events = list.map { e in
      Meeting(
        title: e.title ?? "Event",
        when: e.isAllDay ? "All day" : e.startDate.formatted(date: .omitted, time: .shortened))
    }
    if range.contains(now), let n = list.firstIndex(where: { $0.endDate > now && !$0.isAllDay }) {
      events = Array(events[n...]) + Array(events[..<n])
    }
    message = nil
  }
}

struct Agenda: View {
  @ObservedObject var planner: Planner
  func date(_ offset: Int) -> Date {
    Calendar.current.date(byAdding: .day, value: offset, to: planner.day) ?? planner.day
  }
  var body: some View {
    VStack(spacing: 9) {
      HStack(spacing: 5) {
        Text(planner.day, format: .dateTime.day()).font(.system(size: 31))
        VStack(alignment: .leading) {
          Text(planner.day, format: .dateTime.weekday(.wide))
          Text(planner.day, format: .dateTime.month().year()).foregroundStyle(.secondary).font(
            .system(size: 11))
        }
        Spacer(minLength: 1)
        Button("Today") { planner.day = Date() }.foregroundStyle(Color.gold).font(.caption)
        ForEach([-1, 1], id: \.self) { i in
          Button {
            planner.day = date(i)
          } label: {
            Image(systemName: i < 0 ? "chevron.left" : "chevron.right").tile(21)
          }
        }
      }
      HStack(spacing: 7) {
        ForEach(-2...2, id: \.self) { i in
          Button {
            planner.day = date(i)
          } label: {
            VStack(spacing: 3) {
              Text(date(i), format: .dateTime.weekday(.abbreviated)).font(.system(size: 11))
              Text(date(i), format: .dateTime.day())
            }.frame(width: 39, height: 39).foregroundStyle(i == 0 ? .black : .white)
              .background(i == 0 ? Color.gold : .clear, in: RoundedRectangle(cornerRadius: 11))
          }
        }
      }
      Divider()
      if let message = planner.message {
        Button {
          Task { await planner.connect() }
        } label: {
          Text(message).lineLimit(2).font(.caption).foregroundStyle(.orange)
        }.help("Retry Calendar access")
      } else if !planner.events.isEmpty {
        if planner.example { eventList } else { ScrollView { eventList } }
      } else if planner.connected {
        Text("Nothing scheduled").foregroundStyle(.secondary)
      } else {
        Button {
          Task { await planner.connect() }
        } label: {
          Label("Connect Calendar", systemImage: "calendar.badge.plus").foregroundStyle(Color.gold)
        }
        .help("Read events on this Mac")
      }
      Spacer(minLength: 0)
    }.padding(.top, 6).padding(.horizontal, 6).frame(width: 238, height: 164)
      .onReceive(NotificationCenter.default.publisher(for: .EKEventStoreChanged)) { _ in
        planner.reload()
      }
  }
  var eventList: some View {
    VStack(spacing: 6) {
      ForEach(planner.events) { e in
        HStack {
          Capsule().fill(Color.gold).frame(width: 3, height: 18)
          Text(e.title).help(e.title)
          Spacer()
          Text(e.when).font(.caption).foregroundStyle(.secondary)
        }
      }
    }
  }
}

struct Forecast: Decodable, Sendable {
  struct Now: Decodable {
    let time: Int
    let temperature_2m: Double
    let apparent_temperature: Double
    let weather_code: Int
  }
  struct Hourly: Decodable {
    let time: [Int]
    let temperature_2m: [Double]
    let weather_code: [Int]
  }
  let current: Now
  let hourly: Hourly
  let utc_offset_seconds: Int
  var hours: [Int] {
    Array(hourly.time.indices.filter { hourly.time[$0] > current.time }.prefix(5))
  }
  static func condition(_ code: Int) -> (String, String) {
    switch code {
    case 0: ("Clear", "sun.max.fill")
    case 1, 2: ("Partly cloudy", "cloud.sun.fill")
    case 3: ("Overcast", "cloud.fill")
    case 45, 48: ("Fog", "cloud.fog.fill")
    case 51...57: ("Drizzle", "cloud.drizzle.fill")
    case 71...77, 85, 86: ("Snow", "cloud.snow.fill")
    case 95...99: ("Thunderstorms", "cloud.bolt.rain.fill")
    case 61...67, 80...82: ("Rain", "cloud.rain.fill")
    default: ("Unknown", "questionmark.circle")
    }
  }
}

@MainActor final class WeatherModel: ObservableObject {
  var example = false
  @Published var forecast: Forecast?
  @Published var city = "Choose city"
  @Published var state = "Select a city for a forecast in °C."
  private var request: Task<Void, Never>?
  static let places: [(String, Double, Double)] = [
    ("San Francisco", 37.77, -122.42), ("Austin", 30.27, -97.74), ("Berlin", 52.52, 13.40),
    ("Bengaluru", 12.97, 77.59), ("Dubai", 25.20, 55.27), ("London", 51.51, -0.12),
    ("Los Angeles", 34.05, -118.24), ("Mumbai", 19.08, 72.88), ("New York", 40.71, -74.01),
    ("Paris", 48.86, 2.35), ("São Paulo", -23.55, -46.63), ("Singapore", 1.35, 103.82),
    ("Sydney", -33.87, 151.21), ("Tokyo", 35.68, 139.69), ("Toronto", 43.65, -79.38),
  ]
  func fetch(_ place: (String, Double, Double)) {
    request?.cancel()
    city = place.0
    state = "Loading forecast…"
    forecast = nil
    request = Task {
      do {
        guard
          let url = URL(
            string:
              "https://api.open-meteo.com/v1/forecast?latitude=\(place.1)&longitude=\(place.2)&current=temperature_2m,weather_code,apparent_temperature&hourly=temperature_2m,weather_code&timezone=auto&timeformat=unixtime&forecast_days=2"
          )
        else { throw MediaProblem("Weather URL failed") }
        let (data, response) = try await URLSession.shared.data(from: url)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else {
          throw MediaProblem("Weather service unavailable")
        }
        let result = try JSONDecoder().decode(Forecast.self, from: data)
        guard result.hours.count == 5,
          result.hourly.time.count == result.hourly.temperature_2m.count,
          result.hourly.time.count == result.hourly.weather_code.count
        else { throw MediaProblem("Incomplete hourly forecast") }
        try Task.checkCancellation()
        forecast = result
      } catch {
        if !Task.isCancelled {
          state = error.localizedDescription
          NSLog("Weather: %@", state)
        }
      }
    }
  }
}

struct Weather: View {
  @ObservedObject var model: WeatherModel
  var body: some View {
    VStack(alignment: .leading, spacing: 4) {
      HStack {
        if model.example {
          Label(model.city, systemImage: "chevron.down").bold()
        } else {
          Menu {
            ForEach(WeatherModel.places.indices, id: \.self) { n in
              Button(WeatherModel.places[n].0) { model.fetch(WeatherModel.places[n]) }
            }
          } label: {
            Label(model.city, systemImage: "chevron.down").bold()
          }.menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize()
        }
        Spacer()
        Link("Open-Meteo", destination: URL(string: "https://open-meteo.com/")!).font(
          .system(size: 10)
        ).foregroundStyle(.white.opacity(0.7))
      }
      if let f = model.forecast {
        let now = f.current
        let condition = Forecast.condition(now.weather_code)
        HStack {
          VStack(alignment: .leading, spacing: 0) {
            Text("\(Int(now.temperature_2m.rounded()))°").font(.system(size: 34))
            Text(condition.0)
            Text("Feels like \(Int(now.apparent_temperature.rounded()))°").foregroundStyle(
              .secondary
            ).font(.caption)
          }
          Spacer()
          Image(systemName: condition.1).symbolRenderingMode(.multicolor).font(.system(size: 45))
            .shadow(color: .orange, radius: 13).padding(.trailing, 12)
        }
        Divider()
        HStack(spacing: 2) {
          ForEach(f.hours, id: \.self) { i in
            VStack(spacing: 3) {
              Text(
                String(format: "%02d:00", ((f.hourly.time[i] + f.utc_offset_seconds) / 3600) % 24)
              ).foregroundStyle(.secondary).font(.system(size: 10))
              Image(systemName: Forecast.condition(f.hourly.weather_code[i]).1).symbolRenderingMode(
                .multicolor)
              Text("\(Int(f.hourly.temperature_2m[i].rounded()))°").font(.caption)
            }.frame(maxWidth: .infinity)
          }
        }
      } else {
        Spacer()
        Image(systemName: "cloud.sun.fill").symbolRenderingMode(.multicolor).font(.largeTitle)
        Text(model.state).lineLimit(3).help(model.state)
        Text("Only the city coordinates are sent.").font(.caption).foregroundStyle(.secondary)
        Spacer()
      }
    }.padding(10).frame(width: 238, height: 164)
      .background(
        RadialGradient(
          colors: [.orange.opacity(0.56), .teal.opacity(0.19), .black],
          center: UnitPoint(x: 0.8, y: 0.3), startRadius: 0, endRadius: 124),
        in: RoundedRectangle(cornerRadius: 20))
  }
}
