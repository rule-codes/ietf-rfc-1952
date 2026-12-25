internal import Byte
internal import CRC

extension CRC<UInt32> {

    mutating func take<Bytes>(_ bytes: Bytes) where Bytes: Swift::Collection, Bytes.Element == Byte {
        let taken: Void? = bytes.withContiguousStorageIfAvailable { unsafe update($0) }
        if taken == nil { update(Array(bytes)) }
    }
}
