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
}
