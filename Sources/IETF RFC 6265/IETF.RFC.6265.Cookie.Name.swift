extension IETF.RFC.`6265`.Cookie {

    @frozen public struct Name: Sendable, Hashable {

        public let rawValue: String

        public init(_ rawValue: some StringProtocol) throws(Error) {
            guard !rawValue.isEmpty else { throw .empty }
            for byte in rawValue.utf8 where !Self.isTokenOctet(byte) {
                throw .invalidCharacter(byte)
            }
            self.rawValue = String(rawValue)
        }
    }
}

extension IETF.RFC.`6265`.Cookie.Name: CustomStringConvertible {

    public var description: String { rawValue }
}

extension IETF.RFC.`6265`.Cookie.Name {

    public func matches(_ pair: IETF.RFC.`6265`.Cookie.Pair) -> Bool {
        rawValue == pair.name
    }

    static func isTokenOctet(_ byte: UInt8) -> Bool {
        (0x21...0x7E).contains(byte) && !#"()<>@,;:\"/[]?={}"#.utf8.contains(byte)
    }
}
