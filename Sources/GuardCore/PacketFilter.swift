import Foundation
import Darwin

/// Builds firewall rules. The rules live in a child of Apple's own "com.apple/*" anchor,
/// so /etc/pf.conf is never edited.
public enum PacketFilter {
    public static let anchor = "com.apple/AttentionGuard"

    /// Networks that belong to one blocked company. Only addresses in here are blocked all the time.
    /// LinkedIn, X, Substack, TikTok, Reddit and YouTube use shared networks (Cloudflare, Google, ...).
    /// A permanent block there would break unrelated sites, so those rely on the hosts file.
    static let ownedNetworks: [(String, Int)] = [
        // Meta, AS32934
        ("31.13.24.0", 21), ("31.13.64.0", 18), ("45.64.40.0", 22), ("57.141.0.0", 16), ("57.144.0.0", 14),
        ("66.220.144.0", 20), ("69.63.176.0", 20), ("69.171.224.0", 19), ("74.119.76.0", 22),
        ("102.132.96.0", 20), ("103.4.96.0", 22), ("129.134.0.0", 16), ("157.240.0.0", 16),
        ("173.252.64.0", 18), ("179.60.192.0", 22), ("185.60.216.0", 22), ("185.89.216.0", 22),
        ("204.15.20.0", 22), ("2a03:2880::", 32), ("2620:0:1c00::", 40),
        // X, AS13414
        ("104.244.40.0", 21), ("199.16.156.0", 22), ("199.59.148.0", 22), ("199.96.56.0", 21),
        ("192.133.76.0", 22), ("69.195.160.0", 19), ("209.237.192.0", 19),
        // LinkedIn, AS14413
        ("108.174.0.0", 20), ("185.63.144.0", 22),
    ]

    static func bytes(_ address: String) -> [UInt8]? {
        var v4 = in_addr(), v6 = in6_addr()
        if inet_pton(AF_INET, address, &v4) == 1 { return withUnsafeBytes(of: v4) { Array($0) } }
        if inet_pton(AF_INET6, address, &v6) == 1 { return withUnsafeBytes(of: v6) { Array($0) } }
        return nil
    }

    static func contains(_ network: String, _ prefix: Int, _ address: String) -> Bool {
        guard let a = bytes(network), let b = bytes(address), a.count == b.count else { return false }
        for bit in 0..<prefix {
            let mask = UInt8(0x80) >> UInt8(bit % 8)
            if a[bit / 8] & mask != b[bit / 8] & mask { return false }
        }
        return true
    }

    /// Public addresses only. A bad DNS answer must never cut off the local network.
    public static func isPublic(_ address: String) -> Bool {
        guard bytes(address) != nil else { return false }
        let reserved: [(String, Int)] = [
            ("0.0.0.0", 8), ("10.0.0.0", 8), ("100.64.0.0", 10), ("127.0.0.0", 8), ("169.254.0.0", 16),
            ("172.16.0.0", 12), ("192.168.0.0", 16), ("224.0.0.0", 3),
            ("::", 96), ("::ffff:0:0", 96), ("fc00::", 7), ("fe80::", 10), ("ff00::", 8),
        ]
        return !reserved.contains { contains($0.0, $0.1, address) }
    }

    public static func isOwned(_ address: String) -> Bool {
        ownedNetworks.contains { contains($0.0, $0.1, address) }
    }

    public static func rules(blocking addresses: Set<String>) -> String {
        addresses.filter(isPublic).sorted().map { address in
            let family = address.contains(":") ? "inet6" : "inet"
            return "block return out quick \(family) proto { tcp, udp } from any to \(address)\n"
        }.joined()
    }
}
