extension IETF.RFC.`6265`.Cookie {

    public func value(named name: some StringProtocol) -> String? {
        pairs.first { $0.name == name }?.value
    }

    public func value(named name: IETF.RFC.`6265`.Cookie.Name) -> String? {
        pairs.first(where: name.matches)?.value
    }

    public static func value(named name: some StringProtocol, in header: some StringProtocol) -> String? {
        var found: String?
        Self.forEachSegment(of: header) { segment in
            let pair: Pair
            do throws(Pair.Error) {
                pair = try Pair.parse(segment)
            } catch {
                return true
            }
            guard pair.name == name else { return true }
            found = pair.value
            return false
        }
        return found
    }
}
