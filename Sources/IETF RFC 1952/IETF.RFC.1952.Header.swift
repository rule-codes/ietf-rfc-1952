extension IETF.RFC.`1952` {

    public struct Header: Hashable, Sendable {

        public var modified: UInt32?

        public var kind: Kind

        public var compression: Compression?

        public var system: System

        public var extra: Extra?

        public var name: Text?

        public var comment: Text?

        public var check: Check

        public init(
            modified: UInt32? = nil,
            kind: Kind = .binary,
            compression: Compression? = nil,
            system: System = .unknown,
            extra: Extra? = nil,
            name: Text? = nil,
            comment: Text? = nil,
            check: Check = .unchecked
        ) {
            self.modified = modified
            self.kind = kind
            self.compression = compression
            self.system = system
            self.extra = extra
            self.name = name
            self.comment = comment
            self.check = check
        }
    }
}
