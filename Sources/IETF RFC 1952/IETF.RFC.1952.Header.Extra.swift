public import Byte

extension IETF.RFC.`1952`.Header {

    public struct Extra: Hashable, Sendable {

        public let bytes: [Byte]

        public init?(_ bytes: some Swift.Sequence<Byte>) {
            let bytes = [Byte](bytes)
            guard bytes.count <= Int(UInt16.max) else { return nil }
            self.bytes = bytes
        }
    }
}
