public import Byte
internal import CRC
public import Cardinal
internal import IETF_RFC_1951

extension IETF.RFC.`1952` {

    static var magic: [Byte] { [Byte(0x1F), Byte(0x8B)] }

    static var method: Byte { Byte(8) }

    public static func recognizes<Bytes>(_ input: Bytes) -> Bool
    where Bytes: Swift::Collection, Bytes.Element == Byte {
        input.starts(with: magic)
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
        let header = try Header(input, at: &index)
        let content = try content(input, at: &index, room: room)
        func word() throws(Error) -> UInt32 {
            guard input.endIndex - index >= 4 else { throw .truncated }
            defer { index += 4 }
            return (0..<4).reduce(into: UInt32(0)) { $0 |= UInt32(input[index + $1].underlying) << (8 * $1) }
        }
        guard try word() == CRC<UInt32>.checksum(content, .v42) else { throw .checksum }
        guard try word() == UInt32(truncatingIfNeeded: content.count) else { throw .length }
        return Member(header: header, content: content)
    }

    private static func content(_ input: ArraySlice<Byte>, at index: inout Int, room: Int) throws(Error) -> [Byte] {
        var decompressor = IETF.RFC.`1951`.Decompressor()
        var content: [Byte] = []
        let piece = room == .max ? input.count : 512
        while !decompressor.isFinished {
            guard index < input.endIndex else { throw .truncated }
            do throws(IETF.RFC.`1951`.Error) {
                index = try decompressor.update(input[index..<(index + min(piece, input.endIndex - index))], into: &content)
            } catch {
                throw .deflate(error)
            }
            guard content.count <= room else { throw .oversized(maximum: Cardinal(UInt(room))) }
        }
        return content
    }
}
