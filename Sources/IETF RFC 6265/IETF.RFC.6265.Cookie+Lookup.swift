extension IETF.RFC.`6265`.Cookie {

    /// The value of the first pair whose name is `name`, or `nil` when no pair has that name.
    ///
    /// Names match exactly, with case, as RFC 6265 Section 5.4 sends them. When a name appears more than
    /// once, the first pair in header order wins; later pairs with the same name are ignored. The value is
    /// returned verbatim, so a quoted `cookie-value` keeps its double quotes.
    public func value(named name: some StringProtocol) -> String? {
        pairs.first { $0.name == name }?.value
    }

    /// The value of the first valid pair named `name` in the text of a `Cookie` header field.
    ///
    /// The header is read with ``parse(skippingInvalidPairs:)``: a segment that is not a valid RFC 6265
    /// Section 4.2.1 pair is skipped, and the other pairs still count. When a name appears more than once,
    /// the first valid pair wins. The value is returned verbatim, so a quoted `cookie-value` keeps its
    /// double quotes. Returns `nil` when no valid pair has that name.
    public static func value(named name: some StringProtocol, in header: some StringProtocol) -> String? {
        parse(skippingInvalidPairs: header).value(named: name)
    }
}
