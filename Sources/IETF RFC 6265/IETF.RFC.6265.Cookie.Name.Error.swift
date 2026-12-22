extension IETF.RFC.`6265`.Cookie.Name {

    @frozen public enum Error: Swift::Error, Equatable {

        case empty

        case invalidCharacter(UInt8)
    }
}

extension IETF.RFC.`6265`.Cookie.Name.Error: CustomStringConvertible {
    public var description: String {
        switch self {
        case .empty:
            return "A cookie name is empty (RFC 6265 §4.1.1 cookie-name)"

        case .invalidCharacter(let byte):
            return "A cookie name holds the octet \(byte), which is not a token octet (RFC 6265 §4.1.1 cookie-name)"
        }
    }
}

extension IETF.RFC.`6265`.Cookie.Name.Error: Swift.Hashable {}
