import SwiftUI
import UniformTypeIdentifiers

struct UsageSeries: Sendable {
  let days: [String]
  let tokens: [Int]
  let remaining: Int?
  let reset: String?

  // Read only the selected reports. Retain aggregates, never message contents.
  static func load(_ urls: [URL], provider: Int) throws -> UsageSeries {
    var totals = [String: Int]()
    var remaining: Int?
    var reset: String?
    var latest = ""
    var seen = Set<String>()
    for url in urls {
      guard let size = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize, size <= 50_000_000
      else { throw MediaProblem("Choose files under 50 MB each") }
      let lines = try String(contentsOf: url, encoding: .utf8).split(whereSeparator: \.isNewline)
      var matched = false
      for (n, line) in lines.enumerated() {
        typealias Object = [String: Any]
        guard let row = try JSONSerialization.jsonObject(with: Data(line.utf8)) as? Object else {
          throw MediaProblem("Invalid object at line \(n+1)")
        }
        let timestamp = row["timestamp"] as? String ?? row["day"] as? String ?? ""
        var amount: Int?
        if let tokens = row["tokens"] as? Int {
          amount = tokens
        } else if provider == 0, let payload = row["payload"] as? Object,
          payload["type"] as? String == "token_count"
        {
          guard let info = payload["info"] as? Object,
            let usage = info["last_token_usage"] as? Object
          else { continue }
          amount = usage["total_tokens"] as? Int
          if let limits = payload["rate_limits"] as? Object,
            let primary = limits["primary"] as? Object,
            primary["window_minutes"] as? Int == 300,
            let percent = primary["used_percent"] as? Double, timestamp >= latest
          {
            latest = timestamp
            remaining = Int(min(100, max(0, 100 - percent)))
            if let seconds = primary["resets_at"] as? Double {
              reset = Date(timeIntervalSince1970: seconds).formatted(
                date: .abbreviated, time: .shortened)
            }
          }
        } else if provider == 1, let message = row["message"] as? Object,
          let usage = message["usage"] as? Object
        {
          if let id = message["id"] as? String, !seen.insert(id).inserted { continue }
          let counts = [
            "input_tokens", "output_tokens", "cache_creation_input_tokens",
            "cache_read_input_tokens",
          ].compactMap { usage[$0] as? Int }
          guard !counts.isEmpty, counts.allSatisfy({ (0...1_000_000_000_000).contains($0) }) else {
            throw MediaProblem("Invalid Claude counts")
          }
          amount = counts.reduce(0, +)
        } else {
          continue
        }
        let day = String(timestamp.prefix(10))
        guard let amount, (0...5_000_000_000_000).contains(amount),
          day.wholeMatch(of: /\d{4}-\d{2}-\d{2}/) != nil,
          totals[day, default: 0] <= 1_000_000_000_000_000 - amount
        else { throw MediaProblem("Check usage at line \(n+1)") }
        totals[day, default: 0] += amount
        matched = true
      }
      guard matched else { throw MediaProblem("No matching usage in \(url.lastPathComponent)") }
    }
    let days = Array(totals.keys.sorted().suffix(15))
    guard !days.isEmpty else { throw MediaProblem("No daily totals found") }
    return UsageSeries(
      days: days, tokens: days.map { totals[$0]! }, remaining: remaining, reset: reset)
  }
}
@MainActor final class Usage: ObservableObject {
  @Published var series = [Int: UsageSeries]()
  @Published var error: String?
  @Published var busy = false
  func choose(_ desk: Desk) {
    let picker = NSOpenPanel()
    picker.allowsMultipleSelection = true
    picker.allowedContentTypes = [.json, UTType(filenameExtension: "jsonl") ?? .plainText]
    desk.media.keepOpen = true
    defer { desk.media.keepOpen = false }
    guard picker.runModal() == .OK else { return }
    let urls = picker.urls
    let provider = desk.provider
    busy = true
    error = nil
    Task {
      defer { busy = false }
      do {
        let result = try await Task.detached(priority: .utility) {
          try UsageSeries.load(urls, provider: provider)
        }.value
        series[provider] = result
      } catch {
        self.error = error.localizedDescription
        NSLog("Usage import failed: %@", error.localizedDescription)
      }
    }
  }
}
