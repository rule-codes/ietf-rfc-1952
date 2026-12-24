internal import Binary
internal import Byte
internal import CRC

extension IETF.RFC.`1952`.Header {

    fileprivate enum Flag {}
}

extension IETF.RFC.`1952`.Header.Flag {

    static var text: UInt8 { 0x01 }

    static var check: UInt8 { 0x02 }

    static var extra: UInt8 { 0x04 }

    static var name: UInt8 { 0x08 }

    static var comment: UInt8 { 0x10 }

    static var reserved: UInt8 { 0xE0 }
}

extension IETF.RFC.`1952`.Header {

    func write<Output: RangeReplaceableCollection>(
        level: IETF.RFC.`1951`.Level,
        into output: inout Output
    ) where Output.Element == Byte {
        var flags: UInt8 = 0
        if kind == .text { flags |= Flag.text }
        if check == .checked { flags |= Flag.check }
        if extra != nil { flags |= Flag.extra }
        if name != nil { flags |= Flag.name }
        if comment != nil { flags |= Flag.comment }

        var header = IETF.RFC.`1952`.magic
        header.append(IETF.RFC.`1952`.method)
        header.append(Byte(flags))
        (modified ?? 0).bytes(into: &header, endianness: .little)
        (compression ?? Compression(level)).write(into: &header)
        system.write(into: &header)
        if let extra {
            UInt16(truncatingIfNeeded: extra.bytes.count).bytes(into: &header, endianness: .little)
            header.append(contentsOf: extra.bytes)
        }
        for text in [name, comment] {
            guard let text else { continue }
            header.append(contentsOf: text.bytes)
            header.append(Byte(0))
        }
        if check == .checked {
            UInt16(truncatingIfNeeded: CRC<UInt32>.checksum(header, .v42)).bytes(into: &header, endianness: .little)
        }
        output.append(contentsOf: header)
    }

    init(_ input: ArraySlice<Byte>, at index: inout Int) throws(IETF.RFC.`1952`.Error) {
        let start = index
        func take(_ count: Int) throws(IETF.RFC.`1952`.Error) -> ArraySlice<Byte> {
            guard input.endIndex - index >= count else { throw .truncated }
            defer { index += count }
            return input[index..<(index + count)]
        }
        func word() throws(IETF.RFC.`1952`.Error) -> UInt16 {
            let bytes = try take(2)
            return UInt16(bytes[bytes.startIndex].underlying) | UInt16(bytes[bytes.startIndex + 1].underlying) << 8
        }
        func text() throws(IETF.RFC.`1952`.Error) -> Text {
            guard let end = input[index...].firstIndex(of: Byte(0)), let text = Text(input[index..<end]) else {
                throw .truncated
            }
            index = end + 1
            return text
        }

        for expected in IETF.RFC.`1952`.magic {
            guard try take(1).first == expected else { throw .magic }
        }
        let form = try take(2)
        let first = form.startIndex
        guard form[first] == IETF.RFC.`1952`.method else { throw .method(form[first]) }
        let flags = form[first + 1].underlying
        guard flags & Flag.reserved == 0 else { throw .flags(form[first + 1]) }
        let fixed = try take(6)
        let time = (0..<4).reduce(into: UInt32(0)) { $0 |= UInt32(fixed[first + 2 + $1].underlying) << (8 * $1) }

        self.init(
            modified: time == 0 ? nil : time,
            kind: flags & Flag.text == 0 ? .binary : .text,
            compression: Compression(rawValue: fixed[first + 6]),
            system: System(rawValue: fixed[first + 7]),
            check: flags & Flag.check == 0 ? .unchecked : .checked
        )
        if flags & Flag.extra != 0 {
            let count = Int(try word())
            extra = Extra(try take(count))
        }
        if flags & Flag.name != 0 { name = try text() }
        if flags & Flag.comment != 0 { comment = try text() }
        if check == .checked {
            let computed = UInt16(truncatingIfNeeded: CRC<UInt32>.checksum(input[start..<index], .v42))
            guard try word() == computed else { throw .headerChecksum }
        }
    }
}
