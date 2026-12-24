import Foundation
import IETF_RFC_1123
import IETF_RFC_3986
import Testing

@testable import IETF_RFC_6265

struct `IETF.RFC.6265.Set.Cookie Tests` {}

extension `IETF.RFC.6265.Set.Cookie Tests` {
    @Suite
    struct Unit {
        @Test
        func `Max-Age takes any integer type`() throws {
            let pair = try IETF.RFC.`6265`.Cookie.Pair(name: "id", value: "1")
            #expect(try IETF.RFC.`6265`.Set.Cookie(pair: pair, maxAge: UInt16(60)).maxAge == 60)
            #expect(try IETF.RFC.`6265`.Set.Cookie(pair: pair, maxAge: Int8(-1)).maxAge == -1)
            #expect(try IETF.RFC.`6265`.Set.Cookie(pair: pair, maxAge: UInt64.max).maxAge == Int.max)
            #expect(try IETF.RFC.`6265`.Set.Cookie(pair: pair).maxAge == nil)
        }

        @Test
        func `parses a bare cookie pair`() throws {
            let setCookie = try IETF.RFC.`6265`.Set.Cookie("SID=31d4d96e407aad42")
            #expect(try setCookie.pair == .init(name: "SID", value: "31d4d96e407aad42"))
            #expect(setCookie.expires == nil)
            #expect(setCookie.maxAge == nil)
            #expect(setCookie.domain == nil)
            #expect(setCookie.path == nil)
            #expect(setCookie.secure == false)
            #expect(setCookie.httpOnly == false)
            #expect(setCookie.extensions.isEmpty)
        }

        @Test
        func `parses the RFC 6265 Section 3 examples`() throws {
            let first = try IETF.RFC.`6265`.Set.Cookie("SID=31d4d96e407aad42; Path=/; Secure; HttpOnly")
            #expect(try first.pair == .init(name: "SID", value: "31d4d96e407aad42"))
            #expect(first.path?.description == "/")
            #expect(first.secure == true)
            #expect(first.httpOnly == true)

            let second = try IETF.RFC.`6265`.Set.Cookie("SID=31d4d96e407aad42; Path=/; Domain=example.com")
            #expect(second.path?.description == "/")
            #expect(second.domain?.name == "example.com")

            let third = try IETF.RFC.`6265`.Set.Cookie(
                "lang=en-US; Expires=Wed, 09 Jun 2021 10:18:14 GMT"
            )
            #expect(try third.pair == .init(name: "lang", value: "en-US"))
            #expect(third.expires?.text == "Wed, 09 Jun 2021 10:18:14 GMT")
        }

        @Test
        func `parses Max-Age as an integer`() throws {
            let setCookie = try IETF.RFC.`6265`.Set.Cookie("id=1; Max-Age=3600")
            #expect(setCookie.maxAge == 3600)
        }

        @Test
        func `serializes attributes in grammar order`() throws {
            let setCookie = try IETF.RFC.`6265`.Set.Cookie(
                pair: try .init(name: "SID", value: "31d4d96e407aad42"),
                expires: try .init("Wed, 09 Jun 2021 10:18:14 GMT"),
                maxAge: 3600,
                domain: try IETF.RFC.`1123`.Domain("example.com"),
                path: try IETF.RFC.`3986`.URI.Path("/"),
                secure: true,
                httpOnly: true,
                extensions: ["SameSite=Lax"]
            )
            #expect(
                setCookie.headerValue == "SID=31d4d96e407aad42; "
                    + "Expires=Wed, 09 Jun 2021 10:18:14 GMT; Max-Age=3600; "
                    + "Domain=example.com; Path=/; Secure; HttpOnly; SameSite=Lax"
            )
            #expect(setCookie.description == setCookie.headerValue)
        }
    }

    @Suite
    struct `Edge Case` {
        @Test
        func `empty set-cookie string throws`() {
            #expect(throws: IETF.RFC.`6265`.Set.Cookie.Error.empty) {
                try IETF.RFC.`6265`.Set.Cookie.parse("")
            }
        }

        @Test
        func `missing cookie pair throws`() {
            #expect(
                throws: IETF.RFC.`6265`.Set.Cookie.Error.invalidPair(
                    "Secure",
                    .missingNameValueSeparator("Secure")
                )
            ) {
                try IETF.RFC.`6265`.Set.Cookie.parse("Secure; HttpOnly")
            }
        }

        @Test
        func `non-numeric Max-Age throws`() {
            #expect(throws: IETF.RFC.`6265`.Set.Cookie.Error.invalidMaxAge("soon")) {
                try IETF.RFC.`6265`.Set.Cookie.parse("id=1; Max-Age=soon")
            }
        }

        @Test
        func `negative Max-Age is accepted`() throws {
            let setCookie = try IETF.RFC.`6265`.Set.Cookie("id=1; Max-Age=-1")
            #expect(setCookie.maxAge == -1)
        }

        @Test
        func `attribute names match case-insensitively`() throws {
            let setCookie = try IETF.RFC.`6265`.Set.Cookie(
                "id=1; expires=now; MAX-AGE=1; domain=example.com; PATH=/; secure; HTTPONLY"
            )
            #expect(setCookie.expires?.text == "now")
            #expect(setCookie.maxAge == 1)
            #expect(setCookie.domain?.name == "example.com")
            #expect(setCookie.path?.description == "/")
            #expect(setCookie.secure == true)
            #expect(setCookie.httpOnly == true)
        }

        @Test
        func `last occurrence of a repeated attribute wins`() throws {
            let setCookie = try IETF.RFC.`6265`.Set.Cookie("id=1; Path=/a; Path=/b")
            #expect(setCookie.path?.description == "/b")
        }

        @Test
        func `a leading dot on Domain is ignored`() throws {
            let setCookie = try IETF.RFC.`6265`.Set.Cookie("id=1; Domain=.example.com")
            #expect(setCookie.domain?.name == "example.com")
        }

        @Test
        func `Domain and Path that hold no domain or absolute path are unset`() throws {
            let setCookie = try IETF.RFC.`6265`.Set.Cookie("id=1; Domain=; Path=relative")
            #expect(setCookie.domain == nil)
            #expect(setCookie.path == nil)
        }

        @Test
        func `unknown attributes are collected as extensions`() throws {
            let setCookie = try IETF.RFC.`6265`.Set.Cookie("id=1; SameSite=Strict; Partitioned")
            #expect(setCookie.extensions == ["SameSite=Strict", "Partitioned"])
        }

        @Test
        func `known attribute with unexpected value form falls to extensions`() throws {
            let setCookie = try IETF.RFC.`6265`.Set.Cookie("id=1; Secure=verily")
            #expect(setCookie.secure == false)
            #expect(setCookie.extensions == ["Secure=verily"])
        }

        @Test(arguments: ["now; Domain=evil.example", "now\r\nX: y", "nöw"])
        func `an Expires that would break the header is rejected`(_ expires: String) throws {
            let pair = try IETF.RFC.`6265`.Cookie.Pair(name: "id", value: "1")
            #expect(throws: IETF.RFC.`6265`.Set.Cookie.Error.invalidExpires(expires)) {
                try IETF.RFC.`6265`.Set.Cookie(pair: pair, expires: try .init(expires))
            }
        }

        @Test(arguments: ["SameSite=Lax; Domain=evil.example", "Partitioned\u{0}"])
        func `an extension that would break the header is rejected`(_ value: String) throws {
            let pair = try IETF.RFC.`6265`.Cookie.Pair(name: "id", value: "1")
            #expect(throws: IETF.RFC.`6265`.Set.Cookie.Error.invalidExtension(value)) {
                try IETF.RFC.`6265`.Set.Cookie(pair: pair, extensions: ["Secure", value])
            }
        }

        @Test
        func `a Path holding a semicolon is rejected`() throws {
            let pair = try IETF.RFC.`6265`.Cookie.Pair(name: "id", value: "1")
            let path = try IETF.RFC.`3986`.URI.Path("/a;Domain=evil.example")
            #expect(throws: IETF.RFC.`6265`.Set.Cookie.Error.invalidPath(path.description)) {
                try IETF.RFC.`6265`.Set.Cookie(pair: pair, path: path)
            }
        }

        @Test
        func `a parsed Expires holding a control character is rejected`() {
            #expect(throws: IETF.RFC.`6265`.Set.Cookie.Error.invalidExpires("now\u{7F}")) {
                try IETF.RFC.`6265`.Set.Cookie.parse("id=1; Expires=now\u{7F}")
            }
        }

        @Test
        func `a decoded set-cookie is held to the grammar`() {
            let json = #"{"pair":{"name":"id","value":"1"},"secure":false,"httpOnly":false,"extensions":["a;b"]}"#
            #expect(throws: IETF.RFC.`6265`.Set.Cookie.Error.invalidExtension("a;b")) {
                try JSONDecoder().decode(IETF.RFC.`6265`.Set.Cookie.self, from: Data(json.utf8))
            }
        }

        @Test
        func `Domain and Path are coded as strings`() throws {
            let setCookie = try IETF.RFC.`6265`.Set.Cookie("id=1; Domain=example.com; Path=/a/b")
            let data = try JSONEncoder().encode(setCookie)
            let object = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
            #expect(object["domain"] as? String == "example.com")
            #expect(object["path"] as? String == "/a/b")
            #expect(try JSONDecoder().decode(IETF.RFC.`6265`.Set.Cookie.self, from: data) == setCookie)
        }

        @Test(arguments: [#""domain":"a..b""#, #""path":"/%zz""#])
        func `a decoded Domain or Path that does not parse is corrupted data`(_ member: String) {
            let json =
                #"{"pair":{"name":"id","value":"1"},"secure":false,"httpOnly":false,"extensions":[],"#
                + member + "}"
            #expect {
                try JSONDecoder().decode(IETF.RFC.`6265`.Set.Cookie.self, from: Data(json.utf8))
            } throws: { error in
                guard case DecodingError.dataCorrupted = error else { return false }
                return true
            }
        }

        @Test
        func `optional whitespace around attributes is trimmed`() throws {
            let setCookie = try IETF.RFC.`6265`.Set.Cookie("  id=1 ;  Path = /  ; Secure ")
            #expect(try setCookie.pair == .init(name: "id", value: "1"))
            #expect(setCookie.path?.description == "/")
            #expect(setCookie.secure == true)
        }
    }

    @Suite
    struct Integration {
        @Test
        func `set-cookie value round-trips through parse and serialize`() throws {
            let value =
                "SID=31d4d96e407aad42; Expires=Wed, 09 Jun 2021 10:18:14 GMT; "
                + "Max-Age=3600; Domain=example.com; Path=/; Secure; HttpOnly; SameSite=Lax"
            let setCookie = try IETF.RFC.`6265`.Set.Cookie(value)
            #expect(setCookie.headerValue == value)
            #expect(try IETF.RFC.`6265`.Set.Cookie(setCookie.headerValue) == setCookie)
        }

        @Test
        func `set-cookie pair round-trips into a Cookie header pair`() throws {
            let setCookie = try IETF.RFC.`6265`.Set.Cookie("SID=31d4d96e407aad42; Path=/; Secure")
            let cookie = IETF.RFC.`6265`.Cookie(pairs: [setCookie.pair])
            #expect(cookie.headerValue == "SID=31d4d96e407aad42")
        }
    }
}

extension `IETF.RFC.6265.Set.Cookie Tests` {
    @Test func `a path with a byte outside pchar is percent-encoded`() throws {
        let cookie = try IETF.RFC.`6265`.Set.Cookie("id=1; Path=/a b")
        #expect(cookie.path?.description == "/a%20b")
    }
}
