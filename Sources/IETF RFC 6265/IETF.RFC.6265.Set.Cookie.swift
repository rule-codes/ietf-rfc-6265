public import IETF_RFC_1123
public import IETF_RFC_3986
#if !hasFeature(Embedded)
    import IETF_RFC_1123_Foundation_Integration
    import IETF_RFC_3986_Foundation_Integration
#endif

extension IETF.RFC.`6265`.Set {

    @frozen public struct Cookie: Sendable {

        public var pair: IETF.RFC.`6265`.Cookie.Pair

        // swift-linter:disable:next raw concept
        // REASON: The Expires attribute's text, kept as sent so a Set-Cookie line round-trips; RFC 6265 5.1.1 has user agents parse it leniently and the tests keep expires=now; looked at RFC_3339.DateTime, ISO_8601.DateTime and HTTP.Date, which would lose such values, and none is among this package's dependencies.
        public private(set) var expires: String?

        public var maxAge: Int?

        public var domain: IETF.RFC.`1123`.Domain?

        public private(set) var path: IETF.RFC.`3986`.URI.Path?

        public var secure: Bool

        public var httpOnly: Bool

        public private(set) var extensions: [String]

        public init<MaxAge: BinaryInteger>(
            pair: IETF.RFC.`6265`.Cookie.Pair,
            // swift-linter:disable:next raw concept
            // REASON: The Expires attribute's text, kept as sent so a Set-Cookie line round-trips; RFC 6265 5.1.1 has user agents parse it leniently and the tests keep expires=now; looked at RFC_3339.DateTime, ISO_8601.DateTime and HTTP.Date, which would lose such values, and none is among this package's dependencies.
            expires: String? = nil,
            maxAge: MaxAge? = Int?.none,
            domain: IETF.RFC.`1123`.Domain? = nil,
            path: IETF.RFC.`3986`.URI.Path? = nil,

            secure: Bool = false,

            httpOnly: Bool = false,
            extensions: [String] = []
        ) throws(Error) {
            if let expires, !Self.isAttributeValue(expires) { throw .invalidExpires(expires) }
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

extension IETF.RFC.`6265`.Set.Cookie {

    @available(
        *,
        deprecated,
        message: "rewrite: .init(pair: $0, expires: $1, maxAge: $2 as Int?, domain: $3, path: $4, secure: $5, httpOnly: $6, extensions: $7)"
    )
    @_disfavoredOverload
    public init(
        pair: IETF.RFC.`6265`.Cookie.Pair,
        // swift-linter:disable:next raw concept
        // REASON: The Expires attribute's text, as in the initializer this one forwards to.
        expires: String? = nil,
        maxAge: Int? = nil,
        domain: IETF.RFC.`1123`.Domain? = nil,
        path: IETF.RFC.`3986`.URI.Path? = nil,
        // swift-linter:disable:next bool public parameter
        // REASON: The forwarder keeps the old signature; the initializer it forwards to stores secure as the property of that name.
        secure: Bool = false,
        // swift-linter:disable:next bool public parameter
        // REASON: The forwarder keeps the old signature; the initializer it forwards to stores httpOnly as the property of that name.
        httpOnly: Bool = false,
        extensions: [String] = []
    ) throws(Error) {
        try self.init(
            pair: pair,
            expires: expires,
            maxAge: maxAge as Int?,
            domain: domain,
            path: path,
            secure: secure,
            httpOnly: httpOnly,
            extensions: extensions
        )
    }
}

extension IETF.RFC.`6265`.Set.Cookie: Equatable, Hashable, CustomStringConvertible {

    public var headerValue: String {
        let maxAgeText = maxAge.map { String($0) }
        let domainText = domain?.description
        let pathText = path?.description
        var capacity = pair.name.utf8.count + pair.value.utf8.count + 1
        if let expires { capacity += expires.utf8.count + 10 }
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
        if let expires { result += "; Expires=" + expires }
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
        var expires: String?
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
                expires = String(attributeValue)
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
        let candidate: IETF.RFC.`3986`.URI.Path
        do throws(IETF.RFC.`3986`.URI.Path.Error) {
            candidate = try IETF.RFC.`3986`.URI.Path(value)
        } catch {
            return nil
        }
        return isAttributeValue(candidate.description) ? candidate : nil
    }

    private static func isAttributeValue(_ value: some StringProtocol) -> Bool {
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
            try self.init(
                pair: try container.decode(IETF.RFC.`6265`.Cookie.Pair.self, forKey: .pair),
                expires: try container.decodeIfPresent(String.self, forKey: .expires),
                maxAge: try container.decodeIfPresent(Int.self, forKey: .maxAge),
                domain: try container.decodeIfPresent(IETF.RFC.`1123`.Domain.self, forKey: .domain),
                path: try container.decodeIfPresent(IETF.RFC.`3986`.URI.Path.self, forKey: .path),
                secure: try container.decode(Bool.self, forKey: .secure),
                httpOnly: try container.decode(Bool.self, forKey: .httpOnly),
                extensions: try container.decode([String].self, forKey: .extensions)
            )
        }
    }
#endif
