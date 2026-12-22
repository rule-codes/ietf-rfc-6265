extension IETF.RFC.`6265`.Cookie {

    @frozen public struct Pair {

        public let name: String

        public let value: String

        public init(name: IETF.RFC.`6265`.Cookie.Name, value: String) throws(Error) {
            guard Self.isCookieValue(value) else { throw .invalidValue(value) }
            self.name = name.rawValue
            self.value = value
        }

        public init(name: String, value: String) throws(Error) {
            let checked: IETF.RFC.`6265`.Cookie.Name
            do throws(IETF.RFC.`6265`.Cookie.Name.Error) {
                checked = try IETF.RFC.`6265`.Cookie.Name(name)
            } catch {
                throw .invalidName(name)
            }
            try self.init(name: checked, value: value)
        }
    }
}

extension IETF.RFC.`6265`.Cookie.Pair: Equatable, Hashable, CustomStringConvertible {

    public var serialized: String { "\(name)=\(value)" }

    public var description: String { serialized }

    public static func parse(_ segment: some StringProtocol) throws(Error) -> Self {
        try Self(segment)
    }

    public init(_ segment: some StringProtocol) throws(Error) {
        guard let separator = segment.firstIndex(of: "=") else {
            throw .missingNameValueSeparator(String(segment))
        }
        try self.init(
            name: String(segment[..<separator]),
            value: String(segment[segment.index(after: separator)...])
        )
    }

}

#if !hasFeature(Embedded)
    extension IETF.RFC.`6265`.Cookie.Pair: Codable {

        fileprivate enum CodingKeys: String, CodingKey {
            case name
            case value
        }

        public init(from decoder: any Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            try self.init(
                name: try container.decode(String.self, forKey: .name),
                value: try container.decode(String.self, forKey: .value)
            )
        }
    }
#endif

extension IETF.RFC.`6265`.Cookie.Pair {

    private static func isCookieValue(_ value: String) -> Bool {
        var octets = value.utf8[value.utf8.startIndex...]
        if octets.count >= 2, octets.first == 0x22, octets.last == 0x22 {
            octets = octets.dropFirst().dropLast()
        }
        return octets.allSatisfy { byte in
            byte == 0x21
                || (0x23...0x2B).contains(byte)
                || (0x2D...0x3A).contains(byte)
                || (0x3C...0x5B).contains(byte)
                || (0x5D...0x7E).contains(byte)
        }
    }
}
