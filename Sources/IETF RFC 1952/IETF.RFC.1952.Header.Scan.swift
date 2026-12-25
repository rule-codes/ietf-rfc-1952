internal import Byte

extension IETF.RFC.`1952`.Header {

    struct Scan: Sendable {

        private(set) var bytes: [Byte] = []
        private var field = Field.fixed
    }
}

extension IETF.RFC.`1952`.Header.Scan {

    mutating func take<Input>(from rest: inout Input) throws(IETF.RFC.`1952`.Error) -> Bool
    where Input: Swift::Collection, Input.SubSequence == Input, Input.Element == Byte {
        while field != .whole, let byte = rest.first {
            rest = rest.dropFirst()
            if bytes.isEmpty { bytes.reserveCapacity(10) }
            bytes.append(byte)
            try check(byte)
            advance(past: byte)
        }
        return field == .whole
    }

    private func check(_ byte: Byte) throws(IETF.RFC.`1952`.Error) {
        switch bytes.count {
        case 1:
            guard byte == IETF.RFC.`1952`.magic.first else { throw .magic }

        case 2:
            guard byte == IETF.RFC.`1952`.magic.second else { throw .magic }

        case 4:
            guard bytes[2] == IETF.RFC.`1952`.method else { throw .method(bytes[2]) }
            guard byte.underlying & IETF.RFC.`1952`.Header.Flag.reserved == 0 else { throw .flags(byte) }

        default:
            break
        }
    }

    private mutating func advance(past byte: Byte) {
        switch field {
        case .fixed:
            guard bytes.count == 10 else { return }
            field = has(IETF.RFC.`1952`.Header.Flag.extra) ? .extraLength(end: 12) : afterExtra

        case .extraLength(let end):
            guard bytes.count == end else { return }
            let length = Int(bytes[end - 2].underlying) | Int(bytes[end - 1].underlying) << 8
            field = length == 0 ? afterExtra : .extra(end: end + length)

        case .extra(let end):
            if bytes.count == end { field = afterExtra }

        case .name:
            if byte == Byte(0) { field = afterName }

        case .comment:
            if byte == Byte(0) { field = afterComment }

        case .check(let end):
            if bytes.count == end { field = .whole }

        case .whole:
            break
        }
    }

    private func has(_ flag: UInt8) -> Bool {
        bytes[3].underlying & flag != 0
    }

    private var afterExtra: Field {
        has(IETF.RFC.`1952`.Header.Flag.name) ? .name : afterName
    }

    private var afterName: Field {
        has(IETF.RFC.`1952`.Header.Flag.comment) ? .comment : afterComment
    }

    private var afterComment: Field {
        has(IETF.RFC.`1952`.Header.Flag.check) ? .check(end: bytes.count + 2) : .whole
    }
}
