public import Byte

extension IETF.RFC.`1952`.Header {

    public struct System: RawRepresentable, Hashable, Sendable {

        public let rawValue: Byte

        public init(rawValue: Byte) {
            self.rawValue = rawValue
        }
    }
}

extension IETF.RFC.`1952`.Header.System {

    public static let fat = Self(rawValue: Byte(0))

    public static let amiga = Self(rawValue: Byte(1))

    public static let unix = Self(rawValue: Byte(3))

    public static let hpfs = Self(rawValue: Byte(6))

    public static let macintosh = Self(rawValue: Byte(7))

    public static let ntfs = Self(rawValue: Byte(11))

    public static let unknown = Self(rawValue: Byte(255))
}

extension IETF.RFC.`1952`.Header.System {

    func write<Output: RangeReplaceableCollection>(into output: inout Output) where Output.Element == Byte {
        output.append(rawValue)
    }
}
