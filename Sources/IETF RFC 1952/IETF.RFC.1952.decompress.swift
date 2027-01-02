public import Byte
public import Cardinal
internal import IETF_RFC_1951
internal import Standard_Library_Extensions

extension IETF.RFC.`1952` {

    @usableFromInline
    static var magic: (first: Byte, second: Byte) { (Byte(0x1F), Byte(0x8B)) }

    static var method: Byte { Byte(8) }

    @inlinable
    public static func recognizes<Bytes>(_ input: Bytes) -> Bool
    where Bytes: Swift::Collection, Bytes.Element == Byte {
        var bytes = input.makeIterator()
        return bytes.next() == magic.first && bytes.next() == magic.second
    }

    public static func members<Bytes>(
        _ input: Bytes,
        maximum: Cardinal = .max
    ) throws(Error) -> [Member] where Bytes: Swift::Collection, Bytes.Element == Byte {
        var rest = ArraySlice(input)
        var room = UInt(maximum)
        var members: [Member] = []
        repeat {
            guard members.isEmpty || recognizes(rest) else { throw .trailing }
            members.append(try member(from: &rest, room: &room, maximum: maximum))
        } while !rest.isEmpty
        return members
    }

    public static func member<Bytes>(
        _ input: Bytes,
        maximum: Cardinal = .max
    ) throws(Error) -> (member: Member, rest: [Byte]) where Bytes: Swift::Collection, Bytes.Element == Byte {
        var rest = ArraySlice(input)
        let member = try member(from: &rest, maximum: maximum)
        return (member, [Byte](rest))
    }

    public static func member(
        from input: inout ArraySlice<Byte>,
        maximum: Cardinal = .max
    ) throws(Error) -> Member {
        var rest = input
        var room = UInt(maximum)
        let member = try member(from: &rest, room: &room, maximum: maximum)
        input = rest
        return member
    }

    public static func decompress<Input, Output>(
        _ input: Input,
        into output: inout Output,
        maximum: Cardinal = .max
    ) throws(Error)
    where
        Input: Swift::Collection,
        Input.Element == Byte,
        Output: RangeReplaceableCollection,
        Output.Element == Byte
    {
        for member in try members(input, maximum: maximum) {
            output.append(contentsOf: member.content)
        }
    }

    public static func decompress<Bytes>(
        _ input: Bytes,
        maximum: Cardinal = .max
    ) throws(Error) -> [Byte] where Bytes: Swift::Collection, Bytes.Element == Byte {
        var output: [Byte] = []
        try decompress(input, into: &output, maximum: maximum)
        return output
    }

    private static func member(
        from rest: inout ArraySlice<Byte>,
        room: inout UInt,
        maximum: Cardinal
    ) throws(Error) -> Member {
        var decompressor = Decompressor()
        var content: [Byte] = []
        let bound = room < .max ? Cardinal(room + 1) : .max
        let used = try rest.withUnsafeBufferPointer { bytes throws(Error) in
            var remaining = unsafe bytes[...]
            try unsafe decompressor.take(from: &remaining, into: &content, maximum: bound)
            return unsafe remaining.startIndex
        }
        rest = rest.dropFirst(used)
        let count = UInt(content.count)
        guard count <= room else { throw .oversized(maximum: maximum) }
        guard decompressor.isFinished, let header = decompressor.header else { throw .truncated }
        room -= count
        return Member(header: header, content: content)
    }
}
