#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Byte
    import IETF_RFC_1952
    import Testing

    extension Allocations {
        static let text: [Byte] = Swift.Array("hello, hello, hello".utf8).map { Byte($0) }
        static let gzipped: [Byte] = IETF.RFC.`1952`.compress(text)

        @Test
        func `compress`() {
            Self.record("IETF.RFC.`1952`.compress(_:level:window:header:)", expected: 10) {
                Benchmark.consume(IETF.RFC.`1952`.compress(Self.text, level: .fast))
            }
            Self.record("IETF.RFC.`1952`.compress(_:into:level:window:header:)", expected: 10) {
                var output: [Byte] = []
                IETF.RFC.`1952`.compress(Self.text, into: &output, level: .fast)
                Benchmark.consume(output)
            }
            Self.record("IETF.RFC.`1952`.Compressor.finish(into:)", expected: 10) {
                var compressor = IETF.RFC.`1952`.Compressor(level: .fast)
                var output: [Byte] = []
                compressor.update(Self.text, into: &output)
                compressor.finish(into: &output)
                Benchmark.consume(output)
            }
        }

        @Test
        func `decompress`() {
            Self.record("IETF.RFC.`1952`.decompress(_:into:maximum:)", expected: 7) {
                var output: [Byte] = []
                do throws(IETF.RFC.`1952`.Error) {
                    try IETF.RFC.`1952`.decompress(Self.gzipped, into: &output)
                } catch {
                    Benchmark.consume(error)
                }
                Benchmark.consume(output)
            }
            Self.record("IETF.RFC.`1952`.member(from:maximum:)", expected: 5) {
                var input = Self.gzipped[...]
                do throws(IETF.RFC.`1952`.Error) {
                    Benchmark.consume(try IETF.RFC.`1952`.member(from: &input))
                } catch {
                    Benchmark.consume(error)
                }
            }
        }
    }
#endif
