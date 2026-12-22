import Foundation
import IETF_RFC
import IETF_RFC_6265
import Testing

enum `IETF.RFC.6265.Set.Cookie.Expires Tests` {}

extension `IETF.RFC.6265.Set.Cookie.Expires Tests` {
    @Suite struct `The text form of a cookie's parts` {
        private typealias Expires = IETF.RFC.`6265`.Set.Cookie.Expires

        @Test
        func `a name, a pair and an expiry interpolate as they stand on the wire`() throws {
            let name = try IETF.RFC.`6265`.Cookie.Name("session")
            let pair = try IETF.RFC.`6265`.Cookie.Pair(name: name, value: "\"abc\"")
            let expires = try Expires("Wed, 09 Jun 2021 10:18:14 GMT")
            #expect("\(name)" == "session")
            #expect("\(pair)" == "session=\"abc\"")
            #expect("\(expires)" == "Wed, 09 Jun 2021 10:18:14 GMT")
        }

        @Test
        func `an expiry is coded as its text alone and a bad text is refused`() throws {
            let expires = try Expires("Wed, 09 Jun 2021 10:18:14 GMT")
            let data = try JSONEncoder().encode(expires)
            #expect(String(decoding: data, as: UTF8.self) == "\"Wed, 09 Jun 2021 10:18:14 GMT\"")
            #expect(try JSONDecoder().decode(Expires.self, from: data) == expires)
            #expect(throws: IETF.RFC.`6265`.Set.Cookie.Error.self) {
                try JSONDecoder().decode(Expires.self, from: Data("\"a;b\"".utf8))
            }
        }
    }
}
