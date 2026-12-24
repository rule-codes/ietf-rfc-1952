import Product_Macro

extension IETF.RFC.`1952` {

    @Memberwise
    public struct Header: Hashable, Sendable {

        public var modified: UInt32?

        public var kind: Kind = .binary

        public var compression: Compression?

        public var system: System = .unknown

        public var extra: Extra?

        public var name: Text?

        public var comment: Text?

        public var check: Check = .unchecked
    }
}
