internal import Byte
internal import CRC

extension IETF.RFC.`1952`.Header {

    struct Scan: Sendable {

        private(set) var header = IETF.RFC.`1952`.Header()
        private var field = Field.magic
        private var flags: UInt8 = 0
        private var held: [Byte] = []
        private var checksum = CRC<UInt32>(.v42)
    }
}

extension IETF.RFC.`1952`.Header.Scan {

    var isRecognized: Bool {
        switch field {
        case .magic, .magicEnd: false
        default: true
        }
    }

    mutating func take<Input>(from rest: inout Input) throws(IETF.RFC.`1952`.Error) -> Bool
    where Input: Swift::Collection, Input.SubSequence == Input, Input.Element == Byte {
        while let byte = rest.popFirst() {
            checksum.update(CollectionOfOne(byte))
            guard let next = try next(after: byte) else { return true }
            field = next
        }
        return false
    }

    private mutating func next(after byte: Byte) throws(IETF.RFC.`1952`.Error) -> Field? {
        switch field {
        case .magic:
            guard byte == IETF.RFC.`1952`.magic.first else { throw .magic }
            return .magicEnd

        case .magicEnd:
            guard byte == IETF.RFC.`1952`.magic.second else { throw .magic }
            return .method

        case .method:
            guard byte == IETF.RFC.`1952`.method else { throw .method(byte) }
            return .flags

        case .flags:
            flags = byte.underlying
            guard !has(IETF.RFC.`1952`.Header.Flag.reserved) else { throw .flags(byte) }
            header.kind = has(IETF.RFC.`1952`.Header.Flag.text) ? .text : .binary
            header.check = has(IETF.RFC.`1952`.Header.Flag.check) ? .checked : .unchecked
            return .modified(IETF.RFC.`1952`.Number())

        case .modified(var number):
            guard let time = number.take(byte) else { return .modified(number) }
            header.modified = time == 0 ? nil : time
            return .compression

        case .compression:
            header.compression = IETF.RFC.`1952`.Header.Compression(rawValue: byte)
            return .system

        case .system:
            header.system = IETF.RFC.`1952`.Header.System(rawValue: byte)
            return has(IETF.RFC.`1952`.Header.Flag.extra) ? .extraLength(IETF.RFC.`1952`.Number()) : afterExtra

        case .extraLength(var number):
            guard let length = number.take(byte) else { return .extraLength(number) }
            header.extra = IETF.RFC.`1952`.Header.Extra([])
            return length == 0 ? afterExtra : .extra(length: Int(length))

        case .extra(let length):
            held.append(byte)
            guard held.count == length else { return field }
            header.extra = IETF.RFC.`1952`.Header.Extra(held)
            held = []
            return afterExtra

        case .name:
            guard byte == Byte(0) else {
                held.append(byte)
                return field
            }
            header.name = IETF.RFC.`1952`.Header.Text(held)
            held = []
            return afterName

        case .comment:
            guard byte == Byte(0) else {
                held.append(byte)
                return field
            }
            header.comment = IETF.RFC.`1952`.Header.Text(held)
            return afterComment

        case .check(var number, let computed):
            guard let stated = number.take(byte) else { return .check(number, computed: computed) }
            guard stated == computed else { throw .headerChecksum }
            return nil
        }
    }

    private func has(_ flag: UInt8) -> Bool {
        flags & flag != 0
    }

    private var afterExtra: Field? {
        has(IETF.RFC.`1952`.Header.Flag.name) ? .name : afterName
    }

    private var afterName: Field? {
        has(IETF.RFC.`1952`.Header.Flag.comment) ? .comment : afterComment
    }

    private var afterComment: Field? {
        guard has(IETF.RFC.`1952`.Header.Flag.check) else { return nil }
        return .check(IETF.RFC.`1952`.Number(), computed: UInt16(truncatingIfNeeded: checksum.value))
    }
}
