import Foundation
import Darwin

final class SSDPDiscovery {
    static func discover(timeout: TimeInterval = 2.5) async -> [DiscoveredTV] {
        let ips = await Task.detached(priority: .userInitiated) {
            scanSSDP(timeout: timeout)
        }.value

        var results: [DiscoveredTV] = []
        await withTaskGroup(of: DiscoveredTV?.self) { group in
            for ip in ips {
                group.addTask {
                    await fetchTVInfo(ip: ip)
                }
            }
            for await tv in group {
                if let tv { results.append(tv) }
            }
        }
        return results.sorted { $0.name < $1.name }
    }

    static func fetchTVInfo(ip: String) async -> DiscoveredTV? {
        guard let url = URL(string: "http://\(ip):8001/api/v2/") else { return nil }
        var request = URLRequest(url: url, timeoutInterval: 2.0)
        request.httpMethod = "GET"

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse, http.statusCode == 200 else { return nil }
            guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                  let device = json["device"] as? [String: Any] else { return nil }

            let name = (device["name"] as? String) ?? "Samsung TV"
            let model = (device["modelName"] as? String) ?? "Samsung Smart TV"
            let mac = (device["wifiMac"] as? String) ?? ""
            let tokenSupport = (device["TokenAuthSupport"] as? String)?.lowercased() == "true"
            return DiscoveredTV(ip: ip, name: name, model: model, mac: mac, tokenAuthSupported: tokenSupport)
        } catch {
            return nil
        }
    }

    private static func scanSSDP(timeout: TimeInterval) -> Set<String> {
        var foundIPs = Set<String>()
        let sock = socket(AF_INET, SOCK_DGRAM, IPPROTO_UDP)
        guard sock >= 0 else { return foundIPs }
        defer { close(sock) }

        var reuse: Int32 = 1
        setsockopt(sock, SOL_SOCKET, SO_REUSEADDR, &reuse, socklen_t(MemoryLayout<Int32>.size))

        var tv = timeval(tv_sec: 0, tv_usec: 300_000)
        setsockopt(sock, SOL_SOCKET, SO_RCVTIMEO, &tv, socklen_t(MemoryLayout<timeval>.size))

        var mcastAddr = sockaddr_in()
        mcastAddr.sin_len = UInt8(MemoryLayout<sockaddr_in>.size)
        mcastAddr.sin_family = sa_family_t(AF_INET)
        mcastAddr.sin_port = UInt16(1900).bigEndian
        inet_pton(AF_INET, "239.255.255.250", &mcastAddr.sin_addr)

        let searchTargets = [
            "urn:samsung.com:device:RemoteControlReceiver:1",
            "ssdp:all"
        ]

        for st in searchTargets {
            let query = "M-SEARCH * HTTP/1.1\r\nHOST: 239.255.255.250:1900\r\nMAN: \"ssdp:discover\"\r\nMX: 2\r\nST: \(st)\r\n\r\n"
            if let data = query.data(using: .utf8) {
                data.withUnsafeBytes { ptr in
                    withUnsafePointer(to: &mcastAddr) { addrPtr in
                        addrPtr.withMemoryRebound(to: sockaddr.self, capacity: 1) { saPtr in
                            _ = sendto(sock, ptr.baseAddress, data.count, 0, saPtr, socklen_t(MemoryLayout<sockaddr_in>.size))
                        }
                    }
                }
            }
        }

        let deadline = Date().addingTimeInterval(timeout)
        var buffer = [UInt8](repeating: 0, count: 4096)
        var senderAddr = sockaddr_in()
        var senderLen = socklen_t(MemoryLayout<sockaddr_in>.size)

        while Date() < deadline {
            let received = withUnsafeMutablePointer(to: &senderAddr) { addrPtr in
                addrPtr.withMemoryRebound(to: sockaddr.self, capacity: 1) { saPtr in
                    recvfrom(sock, &buffer, buffer.count, 0, saPtr, &senderLen)
                }
            }
            if received > 0 {
                var ipBuf = [CChar](repeating: 0, count: Int(INET_ADDRSTRLEN))
                var addrCopy = senderAddr.sin_addr
                inet_ntop(AF_INET, &addrCopy, &ipBuf, socklen_t(INET_ADDRSTRLEN))
                let senderIP = String(cString: ipBuf)
                if !senderIP.isEmpty {
                    foundIPs.insert(senderIP)
                }
            }
        }
        return foundIPs
    }
}
