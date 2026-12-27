import Darwin
import IOKit.ps
import SwiftUI

struct Metric {
  let title: String
  let number: String
  let rows: [String]
  let level: Int
}

struct Reading {
  var cpu = host_cpu_load_info()
  var rx: UInt64 = 0
  var tx: UInt64 = 0
  let time = ProcessInfo.processInfo.systemUptime
  init() throws {
    let host = mach_host_self()
    defer { mach_port_deallocate(mach_task_self_, host) }
    var count = mach_msg_type_number_t(MemoryLayout.size(ofValue: cpu) / 4)
    let result = withUnsafeMutablePointer(to: &cpu) { p in
      p.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
        host_statistics(host, HOST_CPU_LOAD_INFO, $0, &count)
      }
    }
    guard result == KERN_SUCCESS else { throw MediaProblem("CPU read failed (\(result))") }
    var head: UnsafeMutablePointer<ifaddrs>?
    guard getifaddrs(&head) == 0, let head else {
      throw MediaProblem("Network interfaces unavailable")
    }
    defer { freeifaddrs(head) }
    var node: UnsafeMutablePointer<ifaddrs>? = head
    while let ptr = node {
      let item = ptr.pointee
      node = item.ifa_next
      guard item.ifa_addr?.pointee.sa_family == UInt8(AF_LINK),
        item.ifa_flags & UInt32(IFF_LOOPBACK) == 0, let data = item.ifa_data
      else { continue }
      let d = data.assumingMemoryBound(to: if_data.self).pointee
      rx += UInt64(d.ifi_ibytes)
      tx += UInt64(d.ifi_obytes)
    }
  }
  func metrics(_ prior: Reading?, battery: Int?, source: String) throws -> [Metric] {
    let host = mach_host_self()
    defer { mach_port_deallocate(mach_task_self_, host) }
    var vm = vm_statistics64()
    var count = mach_msg_type_number_t(MemoryLayout.size(ofValue: vm) / 4)
    let result = withUnsafeMutablePointer(to: &vm) { p in
      p.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
        host_statistics64(host, HOST_VM_INFO64, $0, &count)
      }
    }
    guard result == KERN_SUCCESS else { throw MediaProblem("Memory read failed (\(result))") }
    let a = cpu.cpu_ticks
    let b = prior?.cpu.cpu_ticks ?? a
    let user = Double(a.0 &- b.0) + Double(a.3 &- b.3)
    let system = Double(a.1 &- b.1)
    let idle = Double(a.2 &- b.2)
    let sum = max(1, user + system + idle)
    func percent(_ n: Double) -> String { String(format: "%.1f %%", 100 * n / sum) }
    func size(_ n: Double) -> String { String(format: "%.2f GB", n / 1e9) }
    let ram = Double(ProcessInfo.processInfo.physicalMemory)
    let page = Double(getpagesize())
    let used =
      (Double(vm.active_count) + Double(vm.wire_count) + Double(vm.compressor_page_count)) * page
    let volume = try URL(fileURLWithPath: NSHomeDirectory()).resourceValues(forKeys: [
      .volumeTotalCapacityKey, .volumeAvailableCapacityKey,
    ])
    guard let space = volume.volumeTotalCapacity, let free = volume.volumeAvailableCapacity,
      space > 0
    else { throw MediaProblem("Volume capacity unavailable") }
    let delta = max(0.01, time - (prior?.time ?? time))
    let down = max(0, Double(rx) - Double(prior?.rx ?? rx)) / delta
    let up = max(0, Double(tx) - Double(prior?.tx ?? tx)) / delta
    func speed(_ n: Double) -> String {
      n > 1e6 ? String(format: "%.2f MB/s", n / 1e6) : String(format: "%.1f KB/s", n / 1e3)
    }
    let process = ProcessInfo.processInfo
    let thermal = process.thermalState
    let heat: String
    switch thermal {
    case .nominal: heat = "Nominal"
    case .fair: heat = "Fair"
    case .serious: heat = "Serious"
    case .critical: heat = "Critical"
    @unknown default: heat = "Unknown"
    }
    return [
      Metric(
        title: "All cores", number: prior == nil ? "Sampling…" : percent(user + system),
        rows: prior == nil ? ["—", "—", "—"] : [percent(user), percent(system), percent(idle)],
        level: Int(100 * (user + system) / sum)),
      Metric(
        title: "Active + wired + compressed", number: size(used),
        rows: [
          size(Double(vm.active_count) * page), size(Double(vm.wire_count) * page),
          size(Double(vm.compressor_page_count) * page),
        ], level: Int(100 * used / ram)),
      Metric(
        title: "Power", number: battery.map { "\($0)%" } ?? "Desktop",
        rows: [source, heat, process.isLowPowerModeEnabled ? "On" : "Off"], level: battery ?? 0),
      Metric(
        title: "Home volume free", number: size(Double(free)),
        rows: [size(Double(space)), size(Double(space - free)), size(Double(free))],
        level: Int(100 * Double(free) / Double(space))),
      Metric(
        title: "Received + sent", number: prior == nil ? "Sampling…" : speed(down + up),
        rows: [speed(down), speed(up), String(format: "%.1f s", delta)],
        level: Int(min(100, (down + up) / 100000))),
    ]
  }
}

@MainActor final class Monitor: ObservableObject {
  @Published var battery: Int?
  @Published var metrics = [Metric]()
  @Published var error: String?
  var traces = Array(repeating: [Int](), count: 5)
  var source = "AC"
  private var previous: Reading?
  private var previousSource: String?
  private var notice: ((String) -> Void)?
  func start(notify: @escaping (String) -> Void) {
    notice = notify
    Task { [weak self] in
      while let self {
        updatePower()
        do { try await Task.sleep(for: .seconds(12)) } catch { return }
      }
    }
  }
  private func updatePower() {
    guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
      let sources = IOPSCopyPowerSourcesList(info)?.takeRetainedValue() as? [CFTypeRef]
    else {
      battery = nil
      source = "Unavailable"
      NSLog("Power source read failed")
      return
    }
    battery = nil
    source = "AC"
    for item in sources {
      guard
        let data = IOPSGetPowerSourceDescription(info, item)?.takeUnretainedValue()
          as? [String: Any],
        let current = data[kIOPSCurrentCapacityKey] as? Int,
        let maxValue = data[kIOPSMaxCapacityKey] as? Int, maxValue > 0
      else { continue }
      battery = min(100, max(0, 100 * current / maxValue))
      source =
        (data[kIOPSIsChargingKey] as? Bool) == true
        ? "Charging" : (data[kIOPSPowerSourceStateKey] as? String ?? "Unknown")
      break
    }
    if let previousSource, previousSource != source { notice?(source) }
    previousSource = source
  }
  func sample() {
    do {
      let now = try Reading()
      let entries = try now.metrics(previous, battery: battery, source: source)
      previous = now
      for (index, value) in entries.enumerated() {
        traces[index] = Array((traces[index] + [value.level]).suffix(24))
      }
      metrics = entries
      error = nil
    } catch {
      self.error = error.localizedDescription
      NSLog("System readings: %@", error.localizedDescription)
    }
  }
}

struct Battery: View {
  @ObservedObject var monitor: Monitor
  var body: some View {
    ZStack {
      Circle().stroke(.white.opacity(0.18), lineWidth: 2)
      if let percent = monitor.battery {
        Text("\(percent)").font(.system(size: 11, weight: .semibold))
        Circle().trim(from: 0, to: Double(percent) / 100).stroke(
          Color.gold, style: StrokeStyle(lineWidth: 2, lineCap: .round)
        ).rotationEffect(.degrees(-90))
      } else {
        Image(systemName: "waveform.path.ecg").foregroundStyle(Color.gold)
      }
    }.frame(width: 25, height: 25)
  }
}
