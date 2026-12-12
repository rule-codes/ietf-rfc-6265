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
        var capacity = 0
        for pair in pairs { capacity += pair.name.utf8.count + pair.value.utf8.count + 3 }
        var result = ""
        result.reserveCapacity(capacity)
        for pair in pairs {
            if !result.isEmpty { result += "; " }
            result += pair.name
            result += "="
            result += pair.value
        }
        return result
    }

    public var description: String { headerValue }

    public static func parse(_ value: some StringProtocol) throws(Error) -> Self {
        try Self(value)
    }

    public static func parse(skippingInvalidPairs value: some StringProtocol) -> Self {
        var pairs: [Pair] = []
        pairs.reserveCapacity(Self.pairCount(of: value))
        Self.forEachSegment(of: value) { segment in
            do throws(Pair.Error) {
                pairs.append(try Pair.parse(segment))
            } catch {
            }
            return true
        }
        return Self(pairs: pairs)
    }

    public init(_ value: some StringProtocol) throws(Error) {
        guard !value.isEmpty else { throw .emptyCookieString }
        var pairs: [Pair] = []
        pairs.reserveCapacity(Self.pairCount(of: value))
        var failure: IETF.RFC.`6265`.Cookie.Error?
        Self.forEachSegment(of: value) { segment in
            do throws(Pair.Error) {
                pairs.append(try Pair.parse(segment))
                return true
            } catch {
                failure = .invalidPair(String(segment), error)
                return false
            }
        }
        if let failure { throw failure }
        self.pairs = pairs
    }

    static func pairCount(of value: some StringProtocol) -> Int {
        var count = 1
        Self.forEachSegment(of: value) { _ in
            count += 1
            return true
        }
        return count - 1
    }

    static func forEachSegment<Text: StringProtocol>(of value: Text, _ body: (Text.SubSequence) -> Bool) {
        var start = value.startIndex
        var index = value.startIndex
        while index < value.endIndex {
            let next = value.index(after: index)
            if value[index] == ";", next < value.endIndex, value[next] == " " {
                guard body(value[start..<index]) else { return }
                start = value.index(after: next)
                index = start
            } else {
                index = next
            }
        }
        _ = body(value[start...])
    }
}

#if !hasFeature(Embedded)
    extension IETF.RFC.`6265`.Cookie: Codable {}
#endif
