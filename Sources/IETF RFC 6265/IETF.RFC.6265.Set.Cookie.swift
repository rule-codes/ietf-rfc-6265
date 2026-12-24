public import IETF_RFC_1123
public import IETF_RFC_3986

extension IETF.RFC.`6265`.Set {

    @frozen public struct Cookie {

        public var pair: IETF.RFC.`6265`.Cookie.Pair

        public var expires: Expires?

        public var maxAge: Int?

        public var domain: IETF.RFC.`1123`.Domain?

        public private(set) var path: IETF.RFC.`3986`.URI.Path?

        public var secure: Bool

        public var httpOnly: Bool

        public private(set) var extensions: [String]

        public init<MaxAge: BinaryInteger>(
            pair: IETF.RFC.`6265`.Cookie.Pair,
            expires: Expires? = nil,
            maxAge: MaxAge? = Int?.none,
            domain: IETF.RFC.`1123`.Domain? = nil,
            path: IETF.RFC.`3986`.URI.Path? = nil,

            secure: Bool = false,

            httpOnly: Bool = false,
            extensions: [String] = []
        ) throws(Error) {
            if let path, !Self.isAttributeValue(path.description) { throw .invalidPath(path.description) }
            if let invalid = extensions.first(where: { !Self.isAttributeValue($0) }) {
                throw .invalidExtension(invalid)
            }
            self.pair = pair
            self.expires = expires
            self.maxAge = maxAge.map { Int(clamping: $0) }
            self.domain = domain
            self.path = path
            self.secure = secure
            self.httpOnly = httpOnly
            self.extensions = extensions
        }
    }
}

extension IETF.RFC.`6265`.Set.Cookie: Equatable, Hashable, CustomStringConvertible {

    public var headerValue: String {
        let maxAgeText = maxAge.map { String($0) }
        let domainText = domain?.description
        let pathText = path?.description
        var capacity = pair.name.utf8.count + pair.value.utf8.count + 1
        if let expires { capacity += expires.text.utf8.count + 10 }
        if let maxAgeText { capacity += maxAgeText.utf8.count + 10 }
        if let domainText { capacity += domainText.utf8.count + 9 }
        if let pathText { capacity += pathText.utf8.count + 7 }
        if secure { capacity += 8 }
        if httpOnly { capacity += 10 }
        for item in extensions { capacity += item.utf8.count + 2 }
        var result = ""
        result.reserveCapacity(capacity)
        result += pair.name
        result += "="
        result += pair.value
        if let expires { result += "; Expires=" + expires.text }
        if let maxAgeText { result += "; Max-Age=" + maxAgeText }
        if let domainText { result += "; Domain=" + domainText }
        if let pathText { result += "; Path=" + pathText }
        if secure { result += "; Secure" }
        if httpOnly { result += "; HttpOnly" }
        for item in extensions { result += "; " + item }
        return result
    }

    public var description: String { headerValue }

    public static func parse(_ value: some StringProtocol) throws(Error) -> Self {
        try Self(value)
    }

    public init(_ value: some StringProtocol) throws(Error) {
        guard !value.isEmpty else { throw .empty }
        let value = Substring(value)
        let first = value.firstIndex(of: ";") ?? value.endIndex
        let pair: IETF.RFC.`6265`.Cookie.Pair
        do throws(IETF.RFC.`6265`.Cookie.Pair.Error) {
            pair = try IETF.RFC.`6265`.Cookie.Pair.parse(Self.trimOWS(value[..<first]))
        } catch {
            throw .invalidPair(String(value[..<first]), error)
        }
        var expires: Expires?
        var maxAge: Int?
        var domain: IETF.RFC.`1123`.Domain?
        var path: IETF.RFC.`3986`.URI.Path?
        var secure = false
        var httpOnly = false
        var extensions: [String] = []

        var rest = first < value.endIndex ? value[value.index(after: first)...] : value[value.endIndex...]
        var more = first < value.endIndex
        while more {
            let end = rest.firstIndex(of: ";") ?? rest.endIndex
            let attribute = Self.trimOWS(rest[..<end])
            more = end < rest.endIndex
            if more { rest = rest[rest.index(after: end)...] }

            let separator = attribute.firstIndex(of: "=")
            let hasValue = separator != nil
            let attributeName = Self.trimOWS(attribute[..<(separator ?? attribute.endIndex)])
            let attributeValue = separator.map { Self.trimOWS(attribute[attribute.index(after: $0)...]) } ?? ""

            if Self.isName(attributeName, "expires") {
                expires = try Expires(String(attributeValue))
            } else if Self.isName(attributeName, "max-age") {
                let isNegative = attributeValue.first == "-"
                let digits = isNegative ? attributeValue.dropFirst() : attributeValue
                guard !digits.isEmpty, digits.utf8.allSatisfy({ (0x30...0x39).contains($0) }) else {
                    throw .invalidMaxAge(String(attributeValue))
                }
                maxAge = Int(attributeValue) ?? (isNegative ? Int.min : Int.max)
            } else if Self.isName(attributeName, "domain") {
                do throws(IETF.RFC.`1123`.Domain.Error) {
                    domain = try IETF.RFC.`1123`.Domain(attributeValue.first == "." ? attributeValue.dropFirst() : attributeValue)
                } catch {
                    domain = nil
                }
            } else if Self.isName(attributeName, "path") {
                path = Self.path(attributeValue)
            } else if !hasValue, Self.isName(attributeName, "secure") {
                secure = true
            } else if !hasValue, Self.isName(attributeName, "httponly") {
                httpOnly = true
            } else {
                extensions.append(String(attribute))
            }
        }
        try self.init(
            pair: pair,
            expires: expires,
            maxAge: maxAge,
            domain: domain,
            path: path,
            secure: secure,
            httpOnly: httpOnly,
            extensions: extensions
        )
    }

    private static func path(_ value: some StringProtocol) -> IETF.RFC.`3986`.URI.Path? {
        guard value.first == "/" else { return nil }
        let allowed = IETF.RFC.`3986`.ByteSet.pathSegment.union(IETF.RFC.`3986`.ByteSet(ascii: "/%"))
        let encoded = String(decoding: IETF.RFC.`3986`.percentEncode(value.utf8, allowing: allowed), as: UTF8.self)
        let candidate: IETF.RFC.`3986`.URI.Path
        do throws(IETF.RFC.`3986`.URI.Path.Error) {
            candidate = try IETF.RFC.`3986`.URI.Path(encoded)
        } catch {
            return nil
        }
        return isAttributeValue(candidate.description) ? candidate : nil
    }

    static func isAttributeValue(_ value: some StringProtocol) -> Bool {
        value.utf8.allSatisfy { byte in (0x20...0x7E).contains(byte) && byte != 0x3B }
    }

    private static func isName(_ name: Substring, _ lowercase: String) -> Bool {
        name.utf8.elementsEqual(lowercase.utf8) { byte, expected in
            ((0x41...0x5A).contains(byte) ? byte | 0x20 : byte) == expected
        }
    }

    private static func trimOWS(_ value: Substring) -> Substring {
        var result = value
        while result.first == " " || result.first == "\t" { result = result.dropFirst() }
        while result.last == " " || result.last == "\t" { result = result.dropLast() }
        return result
    }
}

#if !hasFeature(Embedded)
    extension IETF.RFC.`6265`.Set.Cookie: Codable {
        fileprivate enum CodingKeys: String, CodingKey {
            case pair
            case expires
            case maxAge
            case domain
            case path
            case secure
            case httpOnly
            case extensions
        }

        public init(from decoder: any Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            var domain: IETF.RFC.`1123`.Domain?
            if let text = try container.decodeIfPresent(String.self, forKey: .domain) {
                do throws(IETF.RFC.`1123`.Domain.Error) {
                    domain = try IETF.RFC.`1123`.Domain(text)
                } catch {
                    throw DecodingError.dataCorruptedError(
                        forKey: .domain,
                        in: container,
                        debugDescription: "Invalid RFC 1123 domain: \(error.description)"
                    )
                }
            }
            var path: IETF.RFC.`3986`.URI.Path?
            if let text = try container.decodeIfPresent(String.self, forKey: .path) {
                do throws(IETF.RFC.`3986`.URI.Path.Error) {
                    path = try IETF.RFC.`3986`.URI.Path(text)
                } catch {
                    throw DecodingError.dataCorruptedError(
                        forKey: .path,
                        in: container,
                        debugDescription: "Invalid path: \(error.description)"
                    )
                }
            }
            try self.init(
                pair: try container.decode(IETF.RFC.`6265`.Cookie.Pair.self, forKey: .pair),
                expires: try container.decodeIfPresent(Expires.self, forKey: .expires),
                maxAge: try container.decodeIfPresent(Int.self, forKey: .maxAge),
                domain: domain,
                path: path,
                secure: try container.decode(Bool.self, forKey: .secure),
                httpOnly: try container.decode(Bool.self, forKey: .httpOnly),
                extensions: try container.decode([String].self, forKey: .extensions)
            )
        }

        public func encode(to encoder: any Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encode(pair, forKey: .pair)
            try container.encodeIfPresent(expires, forKey: .expires)
            try container.encodeIfPresent(maxAge, forKey: .maxAge)
            try container.encodeIfPresent(domain?.description, forKey: .domain)
            try container.encodeIfPresent(path?.description, forKey: .path)
            try container.encode(secure, forKey: .secure)
            try container.encode(httpOnly, forKey: .httpOnly)
            try container.encode(extensions, forKey: .extensions)
        }
    }
#endif
