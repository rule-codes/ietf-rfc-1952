import Byte
import IETF_RFC_1952
import Testing

#if os(Linux) || os(macOS)
    import Process
#endif

private typealias Gzip = IETF.RFC.`1952`

@Suite struct `IETF.RFC.1952 Tests` {}

extension `IETF.RFC.1952 Tests` {

    @Test(arguments: [Fixture.tool, Fixture.python])
    func `a file made by gzip or by Python is read with its name and time`(file: [Byte]) throws {
        let (member, rest) = try Gzip.member(file)
        #expect(member.content == Fixture.text && rest.isEmpty)
        #expect(member.header.name == Gzip.Header.Text([Byte](bitPatterns: [UInt8]("hello.txt".utf8))))
        #expect(member.header.modified == 1_700_000_000 && member.header.compression == .best)
    }

    @Test
    func `every field of a header is read, and written back byte for byte`() throws {
        let header = try Gzip.member(Fixture.full).member.header
        #expect(header.kind == .text && header.check == .checked && header.system == .unix)
        #expect(header.extra?.bytes == [Byte](bitPatterns: [UInt8]("ap\u{2}\u{0}hi".utf8)))
        #expect(header.comment?.bytes == [Byte](bitPatterns: [UInt8]("a comment".utf8)))
        let written = Gzip.compress(Fixture.text, level: .best, header: header)
        #expect(try Gzip.member(written).member == Gzip.Member(header: header, content: Fixture.text))
        #expect(written.prefix(40) == Fixture.full.prefix(40))
    }

    @Test
    func `a checked header appended to a filled output is checked from its own start`() throws {
        let earlier = Gzip.compress(Fixture.text)
        var output = earlier
        Gzip.compress(Fixture.text, into: &output, header: Gzip.Header(check: .checked))
        #expect(try Gzip.member([Byte](output.dropFirst(earlier.count))).member.header.check == .checked)
    }

    @Test(arguments: IETF.RFC.`1951`.Level.allCases)
    func `one member written at each level reads back`(level: IETF.RFC.`1951`.Level) throws {
        let input = [Byte]((0..<5_000).map { Byte(UInt8(truncatingIfNeeded: $0 / 7)) })
        #expect(try Gzip.decompress(Gzip.compress(input, level: level)) == input)
    }

    @Test
    func `several members are read one after another, an empty one among them`() throws {
        let file = Fixture.tool + Fixture.empty + Fixture.full
        let members = try Gzip.members(file)
        #expect(members.map(\.content) == [Fixture.text, [], Fixture.text])
        #expect(try Gzip.decompress(file) == Fixture.text + Fixture.text)
        #expect(try Gzip.member(file).rest == Fixture.empty + Fixture.full)
    }

    @Test
    func `members are taken from the front of a slice, and a refused one stays`() throws {
        var rest = (Fixture.tool + Fixture.full)[...]
        #expect(try Gzip.member(from: &rest).content == Fixture.text)
        #expect(rest == Fixture.full[...])
        #expect(throws: Gzip.Error.oversized(maximum: 23)) { try Gzip.member(from: &rest, maximum: 23) }
        #expect(rest == Fixture.full[...])
        #expect(try Gzip.member(from: &rest).content == Fixture.text)
        #expect(rest.isEmpty)
    }

    @Test
    func `a member written for a small window holds no match beyond it`() throws {
        var state: UInt32 = 2_463_534_242
        let block = (0..<1_000).map { _ in
            state ^= state << 13
            state ^= state >> 17
            state ^= state << 5
            return Byte(UInt8(truncatingIfNeeded: state))
        }
        let window = try IETF.RFC.`1951`.Window(bits: 9)
        let small = Gzip.compress(block + block, level: .best, window: window)
        #expect(small.count > 2_000)
        #expect(Gzip.compress(block + block, level: .best).count < 1_100)
        let deflated = small.dropFirst(10).dropLast(8)
        #expect(try IETF.RFC.`1951`.decompress(deflated, window: window) == block + block)
    }

    @Test
    func `each fault has its own error`() {
        let file = Fixture.full
        func changed(_ index: Int, to value: UInt8) -> [Byte] {
            var file = file
            file[index] = Byte(value)
            return file
        }
        let cases: [([Byte], Gzip.Error)] = [
            (changed(0, to: 0x1E), .magic),
            (changed(2, to: 7), .method(Byte(7))),
            (changed(3, to: 0x3F), .flags(Byte(0x3F))),
            (changed(4, to: 1), .headerChecksum),
            (changed(file.count - 8, to: 0), .checksum),
            (changed(file.count - 4, to: 0), .length),
            (file + [Byte(0)], .trailing),
            (Fixture.empty + [Byte(0x1F)], .trailing),
            ([], .truncated),
            ([Byte](changed(2, to: 7).prefix(4)), .method(Byte(7))),
            ([Byte](changed(3, to: 0x3F).prefix(4)), .flags(Byte(0x3F))),
        ]
        for (input, error) in cases {
            #expect(throws: error) { try Gzip.decompress(input) }
        }
    }

    @Test(arguments: [Fixture.full, Fixture.tool])
    func `a file cut short at any byte is refused as truncated`(file: [Byte]) {
        for length in 0..<file.count {
            #expect(throws: Gzip.Error.truncated) { try Gzip.decompress(file.prefix(length)) }
        }
    }

    @Test(arguments: 0..<4)
    func `a wrong CRC32 is refused before the length after it is read whole`(read: Int) {
        var file = Fixture.tool.dropLast(4 - read)
        file[file.endIndex - read - 1] = Byte(~file[file.endIndex - read - 1].underlying)
        #expect(throws: Gzip.Error.checksum) { try Gzip.decompress(file) }
    }

    @Test
    func `the bound holds over all members and stops a small file that grows`() throws {
        #expect(try Gzip.decompress(Fixture.tool + Fixture.tool, maximum: 48).count == 48)
        #expect(throws: Gzip.Error.oversized(maximum: 47)) { try Gzip.decompress(Fixture.tool + Fixture.tool, maximum: 47) }
        let bomb = Gzip.compress([Byte](repeating: Byte(0), count: 4_000_000), level: .best)
        #expect(bomb.count < 20_000)
        #expect(throws: Gzip.Error.oversized(maximum: 1_000)) { try Gzip.decompress(bomb, maximum: 1_000) }
    }

    @Test
    func `a member read in bounded pieces ends where it does read whole`() throws {
        for count in 480..<560 {
            var state: UInt32 = 2_463_534_242
            let input = [Byte](
                (0..<count).map { _ in
                    state ^= state << 13
                    state ^= state >> 17
                    state ^= state << 5
                    return Byte(UInt8(truncatingIfNeeded: state))
                }
            )
            let file = Gzip.compress(input, level: .best)
            #expect(try Gzip.decompress(file + file, maximum: Cardinal(UInt(2 * count))) == input + input)
        }
    }

    @Test
    func `bytes that begin as gzip are recognized`() {
        #expect(Gzip.recognizes(Fixture.tool))
        #expect(!Gzip.recognizes(Fixture.text) && !Gzip.recognizes(Fixture.tool.prefix(1)))
    }

    @Test
    func `a name holds no zero byte and an extra field at most 65,535 bytes`() {
        #expect(Gzip.Header.Text([Byte(0x61), Byte(0)]) == nil)
        #expect(Gzip.Header.Extra([Byte](repeating: Byte(1), count: 65_536)) == nil)
        #expect(Gzip.Header.Extra([Byte](repeating: Byte(1), count: 65_535)) != nil)
    }

    @Test
    func `an extra field without bytes is written and read as one`() throws {
        let header = Gzip.Header(modified: 7, compression: .best, system: .unix, extra: Gzip.Header.Extra([]))
        let written = Gzip.compress(Fixture.text, header: header)
        #expect(written.prefix(12) == [Byte](bitPatterns: [0x1F, 0x8B, 8, 4, 7, 0, 0, 0, 2, 3, 0, 0] as [UInt8])[...])
        #expect(try Gzip.member(written).member == Gzip.Member(header: header, content: Fixture.text))
    }

    @Test(arguments: [1, 0xFF, 0x100, 0x0102_0304, 0x8000_0000, .max - 1, .max] as [UInt32])
    func `a time is read as it was written`(modified: UInt32) throws {
        let header = Gzip.Header(modified: modified)
        #expect(try Gzip.member(Gzip.compress(Fixture.text, header: header)).member.header.modified == modified)
    }

    @Test(arguments: [1, 2, 255, 256, 257, 65_534])
    func `an extra field is read at its length`(count: Int) throws {
        let extra = Gzip.Header.Extra((0..<count).map { Byte(UInt8(truncatingIfNeeded: $0)) })
        let header = Gzip.Header(extra: extra, check: .checked)
        #expect(try Gzip.member(Gzip.compress(Fixture.text, header: header)).member.header.extra == extra)
    }

    @Test
    func `an extra field of the greatest length is read before the name after it`() throws {
        let header = Gzip.Header(
            compression: .unstated,
            extra: Gzip.Header.Extra([Byte](repeating: Byte(0), count: 65_535)),
            name: Gzip.Header.Text([Byte(0x61)]),
            check: .checked
        )
        #expect(try Gzip.member(Gzip.compress(Fixture.text, header: header)).member.header == header)
    }

    @Test(arguments: [(.none, 4), (.fast, 4), (.balanced, 0), (.best, 2)] as [(IETF.RFC.`1951`.Level, UInt8)])
    func `a header states how hard the member was compressed`(level: IETF.RFC.`1951`.Level, stated: UInt8) {
        let written = Gzip.compress(Fixture.text, level: level)
        #expect(written.prefix(10) == [Byte](bitPatterns: [0x1F, 0x8B, 8, 0, 0, 0, 0, 0, stated, 255])[...])
    }

    @Test
    func `content that is not stored in one piece gives the same file`() throws {
        let scattered = (0..<Fixture.text.count).lazy.map { Fixture.text[$0] }
        let written = Gzip.compress(scattered)
        #expect(written == Gzip.compress(Fixture.text))
        #expect(try Gzip.decompress(written.lazy.map { $0 }) == Fixture.text)
    }

    @Test(arguments: [24, UInt(Int.max), UInt.max - 1, UInt.max])
    func `a member is read under each bound that holds its content`(maximum: UInt) throws {
        #expect(try Gzip.decompress(Fixture.tool, maximum: Cardinal(maximum)) == Fixture.text)
    }

    @Test
    func `each error says what is wrong`() {
        let descriptions: [(Gzip.Error, String)] = [
            (.magic, "Input is no gzip member"),
            (.method(Byte(7)), "Unknown compression method: \(Byte(7)) (expected 8 for DEFLATE)"),
            (.flags(Byte(0x3F)), "Reserved flags are set: \(Byte(0x3F))"),
            (.headerChecksum, "Header checksum does not match"),
            (.checksum, "CRC-32 does not match the content"),
            (.length, "Length does not match the content"),
            (.truncated, "Input ends before the member does"),
            (.trailing, "Input goes on after the last member"),
            (.oversized(maximum: 23), "Content is longer than 23 bytes"),
            (
                .deflate(.invalidBlockType(Byte(3))),
                "DEFLATE error: \(IETF.RFC.`1951`.Error.invalidBlockType(Byte(3)))"
            ),
        ]
        for (error, description) in descriptions { #expect(error.description == description) }
    }

    #if os(Linux) || os(macOS)
        @Test(arguments: IETF.RFC.`1951`.Level.allCases)
        func `gzip -t reads what the package writes`(level: IETF.RFC.`1951`.Level) throws {
            let header = try Gzip.member(Fixture.full).member.header
            for file in [Gzip.compress(Fixture.text, level: level), Gzip.compress(Fixture.text, level: level, header: header)] {
                let octal = file.map { byte in
                    let value = byte.underlying
                    return "\\\(value >> 6)\((value >> 3) & 7)\(value & 7)"
                }.joined()
                let output = try Process.Spawn.run(
                    .init(executable: "/bin/sh", arguments: ["-c", "printf '\(octal)' | gzip -t"])
                )
                #expect(output.status == .exited(code: 0))
            }
        }
    #endif
}
