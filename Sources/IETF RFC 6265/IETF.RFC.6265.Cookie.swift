extension IETF.RFC.`6265` {

    @frozen public struct Cookie: Sendable {

        public var pairs: [Pair]

        public init(pairs: [Pair]) {
            self.pairs = pairs
        }
    }
}

extension IETF.RFC.`6265`.Cookie: Equatable, Hashable, CustomStringConvertible {

    public var headerValue: String {
        pairs.map { $0.serialized }.joined(separator: "; ")
    }

    public var description: String { headerValue }

    public static func parse(_ value: some StringProtocol) throws(Error) -> Self {
        try Self(value)
    }

    public static func parse(skippingInvalidPairs value: some StringProtocol) -> Self {
        var pairs: [Pair] = []
        for segment in Self.pairSegments(of: String(value)[...]) {
            let pair: Pair
            do throws(Pair.Error) {
                pair = try Pair.parse(segment)
            } catch {
                continue
            }
            pairs.append(pair)
        }
        return Self(pairs: pairs)
    }

    public init(_ value: some StringProtocol) throws(Error) {
        guard !value.isEmpty else { throw .emptyCookieString }

        var pairs: [Pair] = []
        for segment in Self.pairSegments(of: String(value)[...]) {
            do throws(Pair.Error) {
                pairs.append(try Pair.parse(segment))
            } catch {
                throw .invalidPair(String(segment), error)
            }
        }
        self.pairs = pairs
    }

    private static func pairSegments(of value: Substring) -> [Substring] {
        var segments: [Substring] = []
        var start = value.startIndex
        var index = value.startIndex
        while index < value.endIndex {
            let next = value.index(after: index)
            if value[index] == ";", next < value.endIndex, value[next] == " " {
                segments.append(value[start..<index])
                start = value.index(after: next)
                index = start
            } else {
                index = next
            }
        }
        segments.append(value[start...])
        return segments
    }
}

#if !hasFeature(Embedded)
    extension IETF.RFC.`6265`.Cookie: Codable {}
#endif
