internal import Binary
internal import Byte
internal import CRC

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

        let start = output.count
        output.append(IETF.RFC.`1952`.magic.first)
        output.append(IETF.RFC.`1952`.magic.second)
        output.append(IETF.RFC.`1952`.method)
        output.append(Byte(flags))
        (modified ?? 0).bytes(into: &output, endianness: .little)
        (compression ?? Compression(level)).write(into: &output)
        system.write(into: &output)
        if let extra {
            UInt16(truncatingIfNeeded: extra.bytes.count).bytes(into: &output, endianness: .little)
            output.append(contentsOf: extra.bytes)
        }
        if let name {
            output.append(contentsOf: name.bytes)
            output.append(Byte(0))
        }
        if let comment {
            output.append(contentsOf: comment.bytes)
            output.append(Byte(0))
        }
        if check == .checked {
            var checksum = CRC<UInt32>(.v42)
            checksum.take(output.dropFirst(start))
            UInt16(truncatingIfNeeded: checksum.value).bytes(into: &output, endianness: .little)
        }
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

        guard try take(1).first == IETF.RFC.`1952`.magic.first else { throw .magic }
        guard try take(1).first == IETF.RFC.`1952`.magic.second else { throw .magic }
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
