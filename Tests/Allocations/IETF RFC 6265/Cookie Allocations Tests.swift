#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Foundation
    import IETF_RFC_6265
    import Testing

    extension Allocations {
        typealias Cookie = IETF.RFC.`6265`.Cookie

        @Test
        func `cookie name`() throws {
            let name = try Cookie.Name("sid")
            let pair = try Cookie.Pair(name: "sid", value: "abc")
            Self.record("IETF.RFC.`6265`.Cookie.Name.init(_:)", expected: 0) {
                do { Benchmark.consume(try Cookie.Name("sid")) } catch {}
            }
            Self.record("IETF.RFC.`6265`.Cookie.Name.description", expected: 1) {
                Benchmark.consume(name.description)
            }
            Self.record("IETF.RFC.`6265`.Cookie.Name.matches(_:)", expected: 0) {
                Benchmark.consume(name.matches(pair))
            }
        }

        @Test
        func `cookie pair`() throws {
            let name = try Cookie.Name("sid")
            let pair = try Cookie.Pair(name: "sid", value: "abc")
            Self.record("IETF.RFC.`6265`.Cookie.Pair.init(name:value:)", expected: 0) {
                do { Benchmark.consume(try Cookie.Pair(name: name, value: "abc")) } catch {}
            }
            Self.record("IETF.RFC.`6265`.Cookie.Pair.serialized", expected: 1) {
                Benchmark.consume(pair.serialized)
            }
            Self.record("IETF.RFC.`6265`.Cookie.Pair.description", expected: 1) {
                Benchmark.consume(pair.description)
            }
            Self.record("IETF.RFC.`6265`.Cookie.Pair.parse(_:)", expected: 0) {
                do { Benchmark.consume(try Cookie.Pair.parse("sid=abc")) } catch {}
            }
            Self.record("IETF.RFC.`6265`.Cookie.Pair.init(_:)", expected: 0) {
                do { Benchmark.consume(try Cookie.Pair("sid=abc")) } catch {}
            }
            let decoder = JSONDecoder()
            let data = try JSONEncoder().encode(pair)
            Self.record("IETF.RFC.`6265`.Cookie.Pair.init(from:)", expected: 11) {
                do { Benchmark.consume(try decoder.decode(Cookie.Pair.self, from: data)) } catch {}
            }
        }

        @Test
        func `cookie header`() throws {
            let name = try Cookie.Name("lang")
            let pairs = [try Cookie.Pair(name: "sid", value: "abc"), try Cookie.Pair(name: "lang", value: "en")]
            let cookie = Cookie(pairs: pairs)
            Self.record("IETF.RFC.`6265`.Cookie.init(pairs:)", expected: 0) {
                Benchmark.consume(Cookie(pairs: pairs))
            }
            Self.record("IETF.RFC.`6265`.Cookie.headerValue", expected: 1) {
                Benchmark.consume(cookie.headerValue)
            }
            Self.record("IETF.RFC.`6265`.Cookie.description", expected: 1) {
                Benchmark.consume(cookie.description)
            }
            Self.record("IETF.RFC.`6265`.Cookie.parse(_:)", expected: 1) {
                do { Benchmark.consume(try Cookie.parse("sid=abc; lang=en")) } catch {}
            }
            Self.record("IETF.RFC.`6265`.Cookie.parse(skippingInvalidPairs:)", expected: 3) {
                Benchmark.consume(Cookie.parse(skippingInvalidPairs: "sid=abc; =x; lang=en"))
            }
            Self.record("IETF.RFC.`6265`.Cookie.init(_:)", expected: 1) {
                do { Benchmark.consume(try Cookie("sid=abc; lang=en")) } catch {}
            }
            Self.record("IETF.RFC.`6265`.Cookie.value(named:)", expected: 0) {
                Benchmark.consume(cookie.value(named: name))
                Benchmark.consume(cookie.value(named: "lang"))
            }
            Self.record("IETF.RFC.`6265`.Cookie.value(named:in:)", expected: 0) {
                Benchmark.consume(Cookie.value(named: "lang", in: "sid=abc; lang=en"))
            }
        }

        @Test
        func `set cookie`() throws {
            let pair = try Cookie.Pair(name: "sid", value: "abc")
            let line = "sid=abc; Max-Age=60; Path=/; Secure; HttpOnly"
            let cookie = try IETF.RFC.`6265`.Set.Cookie(line)
            Self.record("IETF.RFC.`6265`.Set.Cookie.init(pair:expires:maxAge:domain:path:secure:httpOnly:extensions:)", expected: 0) {
                do { Benchmark.consume(try IETF.RFC.`6265`.Set.Cookie(pair: pair, maxAge: 60, secure: true, httpOnly: true)) } catch {}
            }
            Self.record("IETF.RFC.`6265`.Set.Cookie.headerValue", expected: 1) {
                Benchmark.consume(cookie.headerValue)
            }
            Self.record("IETF.RFC.`6265`.Set.Cookie.description", expected: 1) {
                Benchmark.consume(cookie.description)
            }
            Self.record("IETF.RFC.`6265`.Set.Cookie.parse(_:)", expected: 1) {
                do { Benchmark.consume(try IETF.RFC.`6265`.Set.Cookie.parse(line)) } catch {}
            }
            Self.record("IETF.RFC.`6265`.Set.Cookie.init(_:)", expected: 1) {
                do { Benchmark.consume(try IETF.RFC.`6265`.Set.Cookie(line)) } catch {}
            }
            let decoder = JSONDecoder()
            let data = try JSONEncoder().encode(cookie)
            Self.record("IETF.RFC.`6265`.Set.Cookie.init(from:)", expected: 20) {
                do { Benchmark.consume(try decoder.decode(IETF.RFC.`6265`.Set.Cookie.self, from: data)) } catch {}
            }
        }
    }
#endif
