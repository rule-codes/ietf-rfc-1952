public import Byte

extension IETF.RFC.`1952`.Header {

    public struct Text: Hashable, Sendable {

        public let bytes: [Byte]

        public init?(_ bytes: some Swift.Sequence<Byte>) {
            let bytes = [Byte](bytes)
            guard !bytes.contains(Byte(0)) else { return nil }
            self.bytes = bytes
        }
    }
}
