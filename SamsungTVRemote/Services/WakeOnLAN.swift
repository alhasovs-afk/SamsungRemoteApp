import Foundation
import Darwin

enum WakeOnLAN {
    /// Отправляет Magic Packet (UDP) для включения ТВ по Wi-Fi / LAN
    static func send(macAddress: String, ipAddress: String? = nil) -> Bool {
        let cleaned = macAddress
            .replacingOccurrences(of: ":", with: "")
            .replacingOccurrences(of: "-", with: "")
            .replacingOccurrences(of: " ", with: "")
            .uppercased()

        guard cleaned.count == 12 else { return false }

        var macBytes: [UInt8] = []
        var idx = cleaned.startIndex
        for _ in 0..<6 {
            let next = cleaned.index(idx, offsetBy: 2)
            guard let byte = UInt8(cleaned[idx..<next], radix: 16) else { return false }
            macBytes.append(byte)
            idx = next
        }

        // Magic Packet: 6 x 0xFF + 16 x MAC
        var packet = [UInt8](repeating: 0xFF, count: 6)
        for _ in 0..<16 {
            packet.append(contentsOf: macBytes)
        }

        var targets = ["255.255.255.255"]
        if let ip = ipAddress, !ip.isEmpty {
            let parts = ip.split(separator: ".")
            if parts.count == 4 {
                targets.append("\(parts[0]).\(parts[1]).\(parts[2]).255")
            }
            targets.append(ip)
        }

        var sentAny = false
        for target in targets {
            for port: UInt16 in [9, 7] {
                if sendUDP(packet: packet, host: target, port: port) {
                    sentAny = true
                }
            }
        }
        return sentAny
    }

    private static func sendUDP(packet: [UInt8], host: String, port: UInt16) -> Bool {
        let sock = socket(AF_INET, SOCK_DGRAM, IPPROTO_UDP)
        guard sock >= 0 else { return false }
        defer { close(sock) }

        var broadcastEnable: Int32 = 1
        setsockopt(sock, SOL_SOCKET, SO_BROADCAST, &broadcastEnable, socklen_t(MemoryLayout<Int32>.size))

        var addr = sockaddr_in()
        addr.sin_len = UInt8(MemoryLayout<sockaddr_in>.size)
        addr.sin_family = sa_family_t(AF_INET)
        addr.sin_port = port.bigEndian
        guard inet_pton(AF_INET, host, &addr.sin_addr) == 1 else { return false }

        let sent = packet.withUnsafeBytes { ptr in
            withUnsafePointer(to: &addr) { addrPtr in
                addrPtr.withMemoryRebound(to: sockaddr.self, capacity: 1) { saPtr in
                    sendto(sock, ptr.baseAddress, packet.count, 0, saPtr, socklen_t(MemoryLayout<sockaddr_in>.size))
                }
            }
        }
        return sent == packet.count
    }
}
