import Foundation
import Darwin

@_silgen_name("noir_chip_temp") private func noirChipTemperature() -> Double
@_silgen_name("noir_power") private func noirPower(_ percentage: UnsafeMutablePointer<Int32>, _ charging: UnsafeMutablePointer<Int32>, _ onBattery: UnsafeMutablePointer<Int32>) -> Int32

struct Telemetry {
    var cpu = 0.0
    var memory = 0.0
    var memoryUsed = 0.0
    var chipTemperature = Double.nan
    var diskUsedPercent = Double.nan
    var diskFreeGB = Double.nan
    var batteryPercent: Int?
    var batteryCharging = false
    var onBattery = false
    var uptime = ProcessInfo.processInfo.systemUptime
    private var lastThermal = Date.distantPast
    private var lastExtraSample = Date.distantPast
    var netDown = 0.0
    var netUp = 0.0
    var interface = "OFFLINE"
    private var lastCPU: (UInt64, UInt64)?
    private var lastNetwork: (UInt64, UInt64, Date)?

    static func networkRates(received: UInt64, sent: UInt64, previous: (UInt64,UInt64), elapsed: Double) -> (Double,Double) {
        let seconds = max(elapsed, 0.1)
        return (Double(received >= previous.0 ? received - previous.0 : 0) / seconds / 1_000_000,
                Double(sent >= previous.1 ? sent - previous.1 : 0) / seconds / 1_000_000)
    }

    static func uptimeText(_ seconds: TimeInterval) -> String {
        let minutes = max(0, Int(seconds / 60))
        let days = minutes / 1440
        if days > 0 { return "UP \(days)D \((minutes % 1440) / 60)H" }
        return "UP \(minutes / 60)H \(minutes % 60)M"
    }

    static func isOnBattery() -> Bool {
        var percentage: Int32 = 0, charging: Int32 = 0, onBattery: Int32 = 0
        return noirPower(&percentage,&charging,&onBattery) != 0 && onBattery != 0
    }

    mutating func sampleExtraMetrics() {
        uptime = ProcessInfo.processInfo.systemUptime
        guard Date().timeIntervalSince(lastExtraSample) >= 15 else { return }
        lastExtraSample = Date()
        if let values = try? URL(fileURLWithPath:"/").resourceValues(forKeys:[.volumeTotalCapacityKey,.volumeAvailableCapacityForImportantUsageKey]),
           let total = values.volumeTotalCapacity, let available = values.volumeAvailableCapacityForImportantUsage,
           total > 0, available >= 0 {
            diskUsedPercent = min(100,max(0,(1 - Double(available) / Double(total)) * 100))
            diskFreeGB = Double(available) / 1_073_741_824
        } else { diskUsedPercent = .nan; diskFreeGB = .nan }
        var percentage: Int32 = 0, charging: Int32 = 0, onBattery: Int32 = 0
        if noirPower(&percentage,&charging,&onBattery) != 0 {
            batteryPercent = Int(percentage)
            batteryCharging = charging != 0
            self.onBattery = onBattery != 0
        } else {
            batteryPercent = nil
            batteryCharging = false
            self.onBattery = false
        }
    }

    private static func networkCounters() -> (UInt64, UInt64, String)? {
        var mib: [Int32] = [CTL_NET, PF_ROUTE, 0, 0, NET_RT_IFLIST2, 0]
        var size = 0
        guard sysctl(&mib, u_int(mib.count), nil, &size, nil, 0) == 0, size > 0 else { return nil }
        let buffer = UnsafeMutableRawPointer.allocate(byteCount:size, alignment:MemoryLayout<if_msghdr2>.alignment)
        defer { buffer.deallocate() }
        guard sysctl(&mib, u_int(mib.count), buffer, &size, nil, 0) == 0 else { return nil }
        var offset = 0
        var received: UInt64 = 0
        var sent: UInt64 = 0
        var firstInterface: String?
        while offset + MemoryLayout<if_msghdr2>.size <= size {
            let message = buffer.advanced(by:offset).loadUnaligned(as:if_msghdr2.self)
            let length = Int(message.ifm_msglen)
            guard length > 0, length <= size - offset else { return nil }
            if message.ifm_type == RTM_IFINFO2, length >= MemoryLayout<if_msghdr2>.size,
               (message.ifm_flags & IFF_UP) != 0 {
                var name = [CChar](repeating:0,count:Int(IF_NAMESIZE))
                let found = name.withUnsafeMutableBufferPointer { if_indextoname(UInt32(message.ifm_index),$0.baseAddress) }
                if found != nil {
                    let interfaceName = String(cString:name)
                    if interfaceName.hasPrefix("en") {
                        let (newReceived, receivedOverflow) = received.addingReportingOverflow(message.ifm_data.ifi_ibytes)
                        let (newSent, sentOverflow) = sent.addingReportingOverflow(message.ifm_data.ifi_obytes)
                        guard !receivedOverflow && !sentOverflow else { return nil }
                        received = newReceived
                        sent = newSent
                        if firstInterface == nil { firstInterface = interfaceName.uppercased() }
                    }
                }
            }
            offset += length
        }
        guard let firstInterface else { return nil }
        return (received,sent,firstInterface)
    }

    mutating func sample(thermalEnabled: Bool = true) {
        sampleExtraMetrics()
        var cpuInfo = host_cpu_load_info()
        var count = mach_msg_type_number_t(MemoryLayout<host_cpu_load_info_data_t>.stride / MemoryLayout<integer_t>.stride)
        let kr = withUnsafeMutablePointer(to: &cpuInfo) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                host_statistics(mach_host_self(), HOST_CPU_LOAD_INFO, $0, &count)
            }
        }
        if kr == KERN_SUCCESS {
            let ticks = cpuInfo.cpu_ticks
            let busy = UInt64(ticks.0) + UInt64(ticks.1) + UInt64(ticks.3)
            let total = busy + UInt64(ticks.2)
            if let old = lastCPU, total > old.1 { cpu = Double(busy - old.0) / Double(total - old.1) * 100 }
            lastCPU = (busy, total)
        }

        var vm = vm_statistics64()
        var vmCount = mach_msg_type_number_t(MemoryLayout<vm_statistics64_data_t>.stride / MemoryLayout<integer_t>.stride)
        let vmResult = withUnsafeMutablePointer(to: &vm) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(vmCount)) {
                host_statistics64(mach_host_self(), HOST_VM_INFO64, $0, &vmCount)
            }
        }
        if vmResult == KERN_SUCCESS {
            let total = Double(ProcessInfo.processInfo.physicalMemory)
            let page = Double(vm_kernel_page_size)
            let used = Double(vm.active_count + vm.wire_count + vm.compressor_page_count) * page
            memory = min(100, used / total * 100)
            memoryUsed = used / 1_073_741_824
        }

        if thermalEnabled && Date().timeIntervalSince(lastThermal) >= 10 {
            chipTemperature = noirChipTemperature()
            lastThermal = Date()
        }

        guard let (received,sent,best) = Self.networkCounters() else {
            netDown = 0; netUp = 0; interface = "OFFLINE"; lastNetwork = nil
            return
        }
        let now = Date()
        if let old = lastNetwork {
            (netDown,netUp) = Self.networkRates(received:received,sent:sent,previous:(old.0,old.1),elapsed:now.timeIntervalSince(old.2))
        }
        lastNetwork = (received, sent, now)
        interface = best
    }
}

