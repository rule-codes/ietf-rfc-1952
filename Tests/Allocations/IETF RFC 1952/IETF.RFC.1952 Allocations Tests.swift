#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Byte
    import IETF_RFC_1952
    import Testing

    struct Scattered: Swift::Collection {
        let base: [Byte]
        var startIndex: Int { base.startIndex }
        var endIndex: Int { base.endIndex }
        func index(after index: Int) -> Int { index + 1 }
        subscript(index: Int) -> Byte { base[index] }
    }

    extension Allocations {
        static let text: [Byte] = [Byte](utf8: "hello, hello, hello")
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
            Self.record("IETF.RFC.`1952`.decompress(_:into:maximum:)", expected: 4) {
                var output: [Byte] = []
                do throws(IETF.RFC.`1952`.Error) {
                    try IETF.RFC.`1952`.decompress(Self.gzipped, into: &output)
                } catch {
                    Benchmark.consume(error)
                }
                Benchmark.consume(output)
            }
            Self.record("IETF.RFC.`1952`.member(from:maximum:)", expected: 2) {
                var input = Self.gzipped[...]
                do throws(IETF.RFC.`1952`.Error) {
                    Benchmark.consume(try IETF.RFC.`1952`.member(from: &input))
                } catch {
                    Benchmark.consume(error)
                }
            }
        }

        @Test
        func `decompress a piece`() {
            Self.record("IETF.RFC.`1952`.Decompressor.update(_:into:maximum:)", expected: 2) {
                var decompressor = IETF.RFC.`1952`.Decompressor()
                var output: [Byte] = []
                output.reserveCapacity(Self.text.count)
                do throws(IETF.RFC.`1952`.Error) {
                    unsafe try Self.gzipped.withUnsafeBufferPointer { buffer throws(IETF.RFC.`1952`.Error) in
                        _ = unsafe try decompressor.update(buffer, into: &output, maximum: .max)
                    }
                } catch {
                    Benchmark.consume(error)
                }
                Benchmark.consume(output)
            }
            Self.record("IETF.RFC.`1952`.Decompressor.update(_:into:)", expected: 6) {
                var decompressor = IETF.RFC.`1952`.Decompressor()
                var output: [Byte] = []
                output.reserveCapacity(Self.text.count)
                do throws(IETF.RFC.`1952`.Error) {
                    _ = try decompressor.update(Scattered(base: Self.gzipped), into: &output)
                } catch {
                    Benchmark.consume(error)
                }
                Benchmark.consume(output)
            }
        }
    }
#endif
