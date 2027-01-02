import Byte
import IETF_RFC_1952
import Testing

private typealias Gzip = IETF.RFC.`1952`

@Suite struct `IETF.RFC.1952.Decompressor Tests` {
    private static func drained(
        _ pieces: [ArraySlice<Byte>],
        maximum: Cardinal
    ) throws(Gzip.Error) -> [Gzip.Member] {
        var decompressor = Gzip.Decompressor()
        var members: [Gzip.Member] = []
        var content: [Byte] = []
        for var piece in pieces {
            repeat {
                var handed: [Byte] = []
                let wasFinished = decompressor.isFinished
                let end = try decompressor.update(piece, into: &handed, maximum: maximum)
                let isNew = !wasFinished || end != piece.startIndex
                piece = piece[end...]
                #expect(handed.count <= Int(clamping: maximum))
                content += handed
                if decompressor.isFinished, isNew, let header = decompressor.header {
                    members.append(Gzip.Member(header: header, content: content))
                    content = []
                }
            } while decompressor.status == .outputWaiting || !piece.isEmpty
        }
        try decompressor.finish()
        return members
    }

    @Test(arguments: [1, 5, 4_096] as [Cardinal])
    func `members cut at every byte are read as they are whole`(maximum: Cardinal) throws {
        let file = Fixture.full + Fixture.tool
        let whole = try Gzip.members(file)
        for split in 0...file.count {
            #expect(try Self.drained([file[..<split], file[split...]], maximum: maximum) == whole)
        }
        #expect(try Self.drained(file.indices.map { file[$0...$0] }, maximum: maximum) == whole)
    }

    @Test
    func `a collection without contiguous storage reads long header fields`() throws {
        let header = Gzip.Header(
            modified: 1,
            kind: .text,
            extra: Gzip.Header.Extra([Byte](repeating: Byte(7), count: 200)),
            name: Gzip.Header.Text([Byte](repeating: Byte(0x61), count: 150)),
            comment: Gzip.Header.Text([Byte](repeating: Byte(0x62), count: 65)),
            check: .checked
        )
        let file = Gzip.compress(Fixture.text, header: header)
        var decompressor = Gzip.Decompressor()
        var output: [Byte] = []
        try decompressor.update(file.lazy.map { $0 }, into: &output)
        try decompressor.finish()
        #expect(output == Fixture.text)
        #expect(decompressor.header?.extra == header.extra)
        #expect(decompressor.header?.name == header.name)
        #expect(decompressor.header?.comment == header.comment)
    }

    @Test(arguments: [Fixture.full, Fixture.tool])
    func `a stream cut short at any byte is truncated`(file: [Byte]) throws {
        for length in 0..<file.count {
            var decompressor = Gzip.Decompressor()
            var output: [Byte] = []
            try decompressor.update(file.prefix(length), into: &output)
            #expect(!decompressor.isFinished)
            #expect(throws: Gzip.Error.truncated) { try decompressor.finish() }
        }
    }

    @Test
    func `each fault is its own error in pieces of one byte, and stays`() {
        func changed(_ index: Int, to value: UInt8) -> [Byte] {
            var file = Fixture.full
            file[index] = Byte(value)
            return file
        }
        let cases: [([Byte], Gzip.Error)] = [
            (changed(0, to: 0x1E), .magic),
            (changed(2, to: 7), .method(Byte(7))),
            (changed(3, to: 0x3F), .flags(Byte(0x3F))),
            (changed(4, to: 1), .headerChecksum),
            (changed(Fixture.full.count - 8, to: 0), .checksum),
            (changed(Fixture.full.count - 4, to: 0), .length),
        ]
        for (input, error) in cases {
            var decompressor = Gzip.Decompressor()
            var output: [Byte] = []
            #expect(throws: error) {
                for byte in input { try decompressor.update([byte], into: &output) }
            }
            #expect(throws: error) { try decompressor.finish() }
        }
    }

    @Test
    func `the header is given as soon as it is read`() throws {
        var decompressor = Gzip.Decompressor()
        var output: [Byte] = []
        let header = try Gzip.member(Fixture.full).member.header
        for (index, byte) in Fixture.full.enumerated() {
            try decompressor.update([byte], into: &output)
            if decompressor.header != nil {
                #expect(decompressor.header == header)
                #expect(output.isEmpty)
                #expect(index == 39)
                return
            }
        }
        Issue.record("No header was given")
    }

    @Test
    func `bytes after a member that begin no member are left over`() throws {
        let file = Fixture.tool + [Byte(0), Byte(1)]
        var decompressor = Gzip.Decompressor()
        var output: [Byte] = []
        let end = try decompressor.update(file, into: &output)
        #expect(end == Fixture.tool.count && decompressor.status == .finished)
        #expect(try decompressor.update(file[end...], into: &output) == end)
        try decompressor.finish()
        #expect(output == Fixture.text)
    }

    @Test
    func `a second member that is no member is trailing`() throws {
        var decompressor = Gzip.Decompressor()
        var output: [Byte] = []
        try decompressor.update(Fixture.tool, into: &output)
        try decompressor.update([Byte(0x1F)], into: &output)
        #expect(throws: Gzip.Error.trailing) { try decompressor.finish() }
        #expect(throws: Gzip.Error.trailing) { try decompressor.update([Byte(0)], into: &output) }
    }

    @Test
    func `content that is no DEFLATE is refused, and stays refused`() {
        let file = Fixture.empty.prefix(10) + [Byte(0x07)]
        let error = Gzip.Error.deflate(.invalidBlockType(Byte(3)))
        var decompressor = Gzip.Decompressor()
        var output: [Byte] = []
        #expect(throws: error) { try decompressor.update(file, into: &output) }
        #expect(throws: error) { try decompressor.update(Fixture.tool, into: &output) }
        #expect(throws: error) { try decompressor.finish() }
        #expect(output.isEmpty && !decompressor.isFinished)
    }

    @Test
    func `an unknown method is refused at its own byte`() {
        var decompressor = Gzip.Decompressor()
        var output: [Byte] = []
        #expect(throws: Gzip.Error.method(Byte(7))) {
            try decompressor.update([Byte(0x1F), Byte(0x8B), Byte(7)], into: &output)
        }
    }

    @Test
    func `a second member cut after its first two bytes is truncated`() throws {
        var decompressor = Gzip.Decompressor()
        var output: [Byte] = []
        try decompressor.update(Fixture.tool, into: &output)
        try decompressor.update(Fixture.tool.prefix(2), into: &output)
        #expect(throws: Gzip.Error.truncated) { try decompressor.finish() }
        #expect(output == Fixture.text)
    }
}
