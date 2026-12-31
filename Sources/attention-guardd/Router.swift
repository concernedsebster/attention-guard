import Darwin
import Foundation

/// Finds the hardware address of the router. It is the same each time the Mac joins a network, and different in each home.
/// A VPN does not hide it, because the routes of the real network stay in the table.
enum Router {
    static func current() -> Set<String> {
        let gateways = Set(messages([CTL_NET, PF_ROUTE, 0, AF_INET, NET_RT_FLAGS, RTF_GATEWAY]).compactMap(gateway))
        guard !gateways.isEmpty else { return [] }
        var found: Set<String> = []
        for (header, addresses) in messages([CTL_NET, PF_ROUTE, 0, AF_INET, NET_RT_FLAGS, RTF_LLINFO]) {
            guard isWired(header.rtm_index), let ip = ipv4(addresses[RTAX_DST]), gateways.contains(ip),
                  let hardware = hardware(addresses[RTAX_GATEWAY]) else { continue }
            found.insert(hardware)
        }
        return found
    }

    /// The router of a default route on Wi-Fi or Ethernet.
    private static func gateway(_ header: rt_msghdr, _ addresses: [Int32: ArraySlice<UInt8>]) -> String? {
        guard isWired(header.rtm_index), let target = addresses[RTAX_DST],
              // The address 0.0.0.0 can be cut short, so missing bytes count as zero.
              target.dropFirst(4).prefix(4).allSatisfy({ $0 == 0 }) else { return nil }
        return ipv4(addresses[RTAX_GATEWAY])
    }

    /// Wi-Fi and Ethernet are "en0", "en1" and so on. A VPN is "utun".
    private static func isWired(_ index: UInt16) -> Bool {
        var name = [CChar](repeating: 0, count: Int(IF_NAMESIZE))
        return if_indextoname(UInt32(index), &name) != nil && String(cString: name).hasPrefix("en")
    }

    private static func ipv4(_ address: ArraySlice<UInt8>?) -> String? {
        guard let bytes = address.map(Array.init), bytes.count >= 8, bytes[1] == UInt8(AF_INET) else { return nil }
        return bytes[4..<8].map(String.init).joined(separator: ".")
    }

    /// sockaddr_dl: byte 5 is the length of the name, byte 6 the length of the address, and the data starts at byte 8.
    private static func hardware(_ address: ArraySlice<UInt8>?) -> String? {
        guard let bytes = address.map(Array.init), bytes.count >= 8, bytes[1] == UInt8(AF_LINK), bytes[6] == 6 else { return nil }
        let start = 8 + Int(bytes[5])
        guard bytes.count >= start + 6 else { return nil }
        return bytes[start..<start + 6].map { String(format: "%02x", $0) }.joined(separator: ":")
    }

    /// The entries of the routing table, with the parts of each one.
    private static func messages(_ query: [Int32]) -> [(rt_msghdr, [Int32: ArraySlice<UInt8>])] {
        var query = query, size = 0
        guard sysctl(&query, UInt32(query.count), nil, &size, nil, 0) == 0, size > 0 else { return [] }
        // Room for entries that appear between the two calls.
        size += 4096
        var data = [UInt8](repeating: 0, count: size)
        guard sysctl(&query, UInt32(query.count), &data, &size, nil, 0) == 0 else { return [] }

        var result: [(rt_msghdr, [Int32: ArraySlice<UInt8>])] = []
        var start = 0
        let headerSize = MemoryLayout<rt_msghdr>.size
        while start + headerSize <= size {
            let header = data[start..<start + headerSize].withUnsafeBytes { $0.loadUnaligned(as: rt_msghdr.self) }
            let end = start + Int(header.rtm_msglen)
            guard header.rtm_msglen > 0, end <= size else { break }
            var addresses: [Int32: ArraySlice<UInt8>] = [:]
            var at = start + headerSize
            for index in 0..<RTAX_MAX where header.rtm_addrs & (1 << index) != 0 && at < end {
                let length = Int(data[at])
                addresses[index] = data[at..<min(at + length, end)]
                // Each part starts at a multiple of 4 bytes. An empty part uses 4 bytes.
                at += length == 0 ? 4 : (length + 3) & ~3
            }
            result.append((header, addresses))
            start = end
        }
        return result
    }
}
