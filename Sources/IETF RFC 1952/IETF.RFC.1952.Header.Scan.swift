internal import Byte
internal import CRC

extension IETF.RFC.`1952`.Header {

    struct Scan: Sendable {

        private(set) var header = IETF.RFC.`1952`.Header()
        private var field = Field.magic
        private var flags: UInt8 = 0
        private var held: [Byte] = []
        private var checksum: CRC<UInt32>? = CRC(.v42)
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
        var failure: IETF.RFC.`1952`.Error?
        let isWhole = unsafe rest.read { bytes in
            do throws(IETF.RFC.`1952`.Error) {
                return unsafe try take(bytes)
            } catch {
                failure = error
                return (0, true)
            }
        }
        if let failure { throw failure }
        return isWhole
    }

    private mutating func take(
        _ bytes: UnsafeBufferPointer<Byte>
    ) throws(IETF.RFC.`1952`.Error) -> (count: Int, isDone: Bool) {
        var count = 0
        while true {
            count += unsafe hold(from: UnsafeBufferPointer(rebasing: bytes[count...]))
            guard count < bytes.count else { return (count, false) }
            let byte = unsafe bytes[count]
            count += 1
            checksum?.update(CollectionOfOne(byte))
            guard let next = try next(after: byte) else { return (count, true) }
            field = next
        }
    }

    private mutating func hold(from bytes: UnsafeBufferPointer<Byte>) -> Int {
        let length: Int
        switch field {
        case .extra(let stated): length = min(bytes.count, max(0, Int(stated) - held.count - 1))
        case .name, .comment: length = unsafe bytes.firstIndex(of: Byte(0)) ?? bytes.count
        default: return 0
        }
        let run = unsafe UnsafeBufferPointer(rebasing: bytes[..<length])
        unsafe held.append(contentsOf: run)
        unsafe checksum?.take(run)
        return length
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
            if header.check == .unchecked { checksum = nil }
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
            return length == 0 ? afterExtra : .extra(length: length)

        case .extra:
            held.append(byte)
            header.extra = IETF.RFC.`1952`.Header.Extra(held)
            held = []
            return afterExtra

        case .name:
            header.name = IETF.RFC.`1952`.Header.Text(held)
            held = []
            return afterName

        case .comment:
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
        guard let checksum else { return nil }
        return .check(IETF.RFC.`1952`.Number(), computed: UInt16(truncatingIfNeeded: checksum.value))
    }
}
