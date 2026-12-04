import Testing

@testable import IETF_RFC_6265

enum `IETF.RFC.6265.Cookie Lookup Tests` {}

extension `IETF.RFC.6265.Cookie Lookup Tests` {
    @Suite
    struct Unit {
        @Test
        func `a name present once returns its value`() {
            #expect(IETF.RFC.`6265`.Cookie.value(named: "lang", in: "SID=31d4d96e407aad42; lang=en-US") == "en-US")
        }

        @Test
        func `a name present twice returns the first value`() {
            #expect(IETF.RFC.`6265`.Cookie.value(named: "a", in: "a=1; b=2; a=3") == "1")
        }

        @Test
        func `a missing name returns nil`() {
            #expect(IETF.RFC.`6265`.Cookie.value(named: "missing", in: "a=1; b=2") == nil)
        }

        @Test
        func `names match with case`() {
            #expect(IETF.RFC.`6265`.Cookie.value(named: "SID", in: "sid=1") == nil)
        }

        @Test
        func `a quoted value is returned verbatim`() {
            #expect(IETF.RFC.`6265`.Cookie.value(named: "a", in: #"x=1; a="quoted""#) == #""quoted""#)
        }

        @Test
        func `the instance lookup reads the parsed pairs`() throws {
            let cookie = try IETF.RFC.`6265`.Cookie("a=1; b=2; a=3")
            #expect(cookie.value(named: "b") == "2")
            #expect(cookie.value(named: "a") == "1")
            #expect(cookie.value(named: "c") == nil)
        }
    }

    @Suite
    struct `Edge Case` {
        @Test
        func `one invalid pair among valid ones is skipped and the others still count`() {
            let header = "a=1; b c=2; junk; d=\"x; e=4"
            #expect(IETF.RFC.`6265`.Cookie.value(named: "a", in: header) == "1")
            #expect(IETF.RFC.`6265`.Cookie.value(named: "e", in: header) == "4")
            #expect(IETF.RFC.`6265`.Cookie.value(named: "b c", in: header) == nil)
            #expect(IETF.RFC.`6265`.Cookie.value(named: "d", in: header) == nil)
        }

        @Test
        func `an invalid first occurrence leaves the first valid one to win`() {
            #expect(IETF.RFC.`6265`.Cookie.value(named: "a", in: "a=1 2; a=3; a=4") == "3")
        }

        @Test
        func `an empty value is found and is empty`() {
            #expect(IETF.RFC.`6265`.Cookie.value(named: "a", in: "a=; b=2")?.isEmpty == true)
        }

        @Test
        func `an empty header returns nil`() {
            #expect(IETF.RFC.`6265`.Cookie.value(named: "a", in: "") == nil)
        }
    }
}
