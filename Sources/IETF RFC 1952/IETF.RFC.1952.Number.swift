internal import Byte

extension IETF.RFC.`1952` {

    struct Number<Value: FixedWidthInteger & UnsignedInteger & Sendable>: Sendable {

        private var value: Value = 0
        private var shift = 0
    }
}

extension IETF.RFC.`1952`.Number {

    mutating func take(_ byte: Byte) -> Value? {
        value |= Value(truncatingIfNeeded: byte.underlying) << shift
        shift += 8
        return shift == Value.bitWidth ? value : nil
    }

    mutating func take<Input>(from rest: inout Input) -> Value?
    where Input: Swift::Collection, Input.SubSequence == Input, Input.Element == Byte {
        var whole: Value?
        _ = unsafe rest.read { bytes in
            var count = 0
            while whole == nil, count < bytes.count {
                whole = unsafe take(bytes[count])
                count += 1
            }
            return (count, whole != nil)
        }
        return whole
    }
}
