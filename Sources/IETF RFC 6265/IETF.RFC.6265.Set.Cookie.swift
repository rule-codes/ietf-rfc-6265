public import IETF_RFC_1123
public import IETF_RFC_3986
#if !hasFeature(Embedded)
    import IETF_RFC_1123_Foundation_Integration
    import IETF_RFC_3986_Foundation_Integration
#endif

extension IETF.RFC.`6265`.Set {

    public struct Cookie: Sendable {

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

        /// A cookie with its attributes. `maxAge` is the Max-Age attribute, a number of seconds that can be 0 or negative (RFC 6265 section 5.2.2), of any integer type; a value outside `Int` is clamped to `Int.min` or `Int.max`, as the parser does.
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
        var components = [pair.serialized]
        if let expires { components.append("Expires=\(expires)") }
        if let maxAge { components.append("Max-Age=\(maxAge)") }
        if let domain { components.append("Domain=\(domain)") }
        if let path { components.append("Path=\(path)") }
        if secure { components.append("Secure") }
        if httpOnly { components.append("HttpOnly") }
        components.append(contentsOf: extensions)
        return components.joined(separator: "; ")
    }

    public var description: String { headerValue }

    public static func parse(_ value: some StringProtocol) throws(Error) -> Self {
        try Self(value)
    }

    public init(_ value: some StringProtocol) throws(Error) {
        guard !value.isEmpty else { throw .empty }
        let string = String(value)[...]
        var segments = string.split(separator: ";", omittingEmptySubsequences: false)[...]

        guard let first = segments.popFirst() else { throw .empty }
        let pair: IETF.RFC.`6265`.Cookie.Pair
        do throws(IETF.RFC.`6265`.Cookie.Pair.Error) {
            pair = try IETF.RFC.`6265`.Cookie.Pair.parse(Self.trimOWS(first))
        } catch {
            throw .invalidPair(String(first), error)
        }
        var expires: String?
        var maxAge: Int?
        var domain: IETF.RFC.`1123`.Domain?
        var path: IETF.RFC.`3986`.URI.Path?
        var secure = false
        var httpOnly = false
        var extensions: [String] = []

        for segment in segments {
            let attribute = Self.trimOWS(segment)
            let parts = attribute.split(
                separator: "=",
                maxSplits: 1,
                omittingEmptySubsequences: false
            )
            let attributeValue = parts.count == 2 ? Self.trimOWS(parts[1]) : ""

            switch Self.trimOWS(parts[0]).lowercased() {
            case "expires":
                expires = String(attributeValue)

            case "max-age":
                let isNegative = attributeValue.first == "-"
                let digits = isNegative ? attributeValue.dropFirst() : attributeValue
                guard !digits.isEmpty, digits.utf8.allSatisfy({ (0x30...0x39).contains($0) }) else {
                    throw .invalidMaxAge(String(attributeValue))
                }
                maxAge = Int(attributeValue) ?? (isNegative ? Int.min : Int.max)

            case "domain":
                do throws(IETF.RFC.`1123`.Domain.Error) {
                    domain = try IETF.RFC.`1123`.Domain(attributeValue.first == "." ? attributeValue.dropFirst() : attributeValue)
                } catch {
                    domain = nil
                }

            case "path":
                path = Self.path(attributeValue)

            case "secure" where parts.count == 1:
                secure = true

            case "httponly" where parts.count == 1:
                httpOnly = true

            default:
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

    /// The Path attribute's value as a path, or `nil` when it does not start with `/`, is not a path, or holds a character that an attribute value cannot hold.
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
