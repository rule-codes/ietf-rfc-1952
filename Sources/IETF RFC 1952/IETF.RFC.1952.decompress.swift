public import Byte
public import Cardinal
internal import IETF_RFC_1951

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
        let input = [Byte](input)[...]
        var members: [Member] = []
        var index = 0
        var left = Int(clamping: maximum)
        repeat {
            guard members.isEmpty || recognizes(input[index...]) else { throw .trailing }
            let member: Member
            do throws(Error) {
                member = try Self.member(input, at: &index, room: left)
            } catch {
                if case .oversized = error { throw .oversized(maximum: maximum) }
                throw error
            }
            left -= member.content.count
            members.append(member)
        } while index < input.endIndex
        return members
    }

    public static func member<Bytes>(
        _ input: Bytes,
        maximum: Cardinal = .max
    ) throws(Error) -> (member: Member, rest: [Byte]) where Bytes: Swift::Collection, Bytes.Element == Byte {
        var rest = [Byte](input)[...]
        let member = try member(from: &rest, maximum: maximum)
        return (member, [Byte](rest))
    }

    public static func member(
        from input: inout ArraySlice<Byte>,
        maximum: Cardinal = .max
    ) throws(Error) -> Member {
        var index = input.startIndex
        do throws(Error) {
            let member = try member(input, at: &index, room: Int(clamping: maximum))
            input = input[index...]
            return member
        } catch {
            if case .oversized = error { throw .oversized(maximum: maximum) }
            throw error
        }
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

    private static func member(_ input: ArraySlice<Byte>, at index: inout Int, room: Int) throws(Error) -> Member {
        var decompressor = Decompressor()
        var content: [Byte] = []
        let bound = room == .max ? Cardinal.max : Cardinal(UInt(room + 1))
        let end = try decompressor.update(input[index...], into: &content, maximum: bound)
        guard content.count <= room else { throw .oversized(maximum: Cardinal(UInt(room))) }
        try decompressor.finish()
        guard let header = decompressor.header else { throw .truncated }
        index = end
        return Member(header: header, content: content)
    }
}
