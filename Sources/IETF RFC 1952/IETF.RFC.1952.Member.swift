public import Byte

extension IETF.RFC.`1952` {

    public struct Member: Hashable, Sendable {

        public var header: Header

        public var content: [Byte]

        public init(header: Header = Header(), content: [Byte]) {
            self.header = header
            self.content = content
        }
    }
}
