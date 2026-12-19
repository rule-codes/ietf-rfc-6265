extension IETF.RFC.`6265`.Set.Cookie {

    @frozen public struct Expires: Sendable {

        public let text: String

        public init(_ text: String) throws(IETF.RFC.`6265`.Set.Cookie.Error) {
            guard IETF.RFC.`6265`.Set.Cookie.isAttributeValue(text) else { throw .invalidExpires(text) }
            self.text = text
        }
    }
}

extension IETF.RFC.`6265`.Set.Cookie.Expires: Equatable, Hashable, CustomStringConvertible {
    public var description: String { text }
}

#if !hasFeature(Embedded)
    extension IETF.RFC.`6265`.Set.Cookie.Expires: Codable {
        public init(from decoder: any Decoder) throws {
            try self.init(try decoder.singleValueContainer().decode(String.self))
        }

        public func encode(to encoder: any Encoder) throws {
            var container = encoder.singleValueContainer()
            try container.encode(text)
        }
    }
#endif
