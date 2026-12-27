import Byte
import IETF_RFC_1952
import Testing

private typealias Gzip = IETF.RFC.`1952`

@Suite struct `IETF.RFC.1952.Compressor Tests` {
    @Test(arguments: IETF.RFC.`1951`.Level.allCases)
    func `pieces written, with a flush between them, are read back`(level: IETF.RFC.`1951`.Level) throws {
        let input = [Byte]((0..<200_000).map { Byte(UInt8(truncatingIfNeeded: $0 / 11)) })
        var compressor = Gzip.Compressor(level: level)
        var decompressor = Gzip.Decompressor()
        var written: [Byte] = []
        var read: [Byte] = []
        var seen = 0
        for start in stride(from: 0, to: input.count, by: 7_777) {
            compressor.update(input[start..<min(start + 7_777, input.count)], into: &written)
            compressor.flush(into: &written)
            try decompressor.update(written[seen...], into: &read)
            seen = written.count
            #expect(read.count == min(start + 7_777, input.count))
        }
        compressor.finish(into: &written)
        try decompressor.update(written[seen...], into: &read)
        try decompressor.finish()
        #expect(read == input)
        #expect(try Gzip.decompress(written) == input)
    }

    @Test
    func `a body far larger than the bound is unpacked a bounded piece at a time`() throws {
        var compressor = Gzip.Compressor()
        var stream: [Byte] = []
        let zeros = [Byte](repeating: Byte(0), count: 1 << 20)
        for _ in 0..<64 { compressor.update(zeros, into: &stream) }
        compressor.finish(into: &stream)
        #expect(stream.count < 100_000)

        var decompressor = Gzip.Decompressor()
        var handed: [Byte] = []
        var rest = stream[...]
        var total = 0
        var largest = 0
        repeat {
            handed.removeAll(keepingCapacity: true)
            rest = rest[try decompressor.update(rest, into: &handed, maximum: 16_384)...]
            total += handed.count
            largest = max(largest, handed.capacity)
        } while decompressor.status == .outputWaiting
        try decompressor.finish()
        #expect(total == 64 << 20)
        #expect(largest <= 65_536)
    }

    @Test
    func `a flush before any content writes the header, and only once`() throws {
        var compressor = Gzip.Compressor(level: .best)
        var written: [Byte] = []
        compressor.flush(into: &written)
        #expect(written.prefix(10) == [Byte](bitPatterns: [0x1F, 0x8B, 8, 0, 0, 0, 0, 0, 2, 255] as [UInt8])[...])
        compressor.update(Fixture.text, into: &written)
        compressor.finish(into: &written)
        #expect(try Gzip.decompress(written) == Fixture.text)
    }

    @Test
    func `a member finished without content is an empty one`() throws {
        let header = Gzip.Header(compression: .unstated, name: Gzip.Header.Text([Byte(0x61)]))
        var written: [Byte] = []
        Gzip.Compressor(header: header).finish(into: &written)
        #expect(try Gzip.members(written) == [Gzip.Member(header: header, content: [])])
    }
}
