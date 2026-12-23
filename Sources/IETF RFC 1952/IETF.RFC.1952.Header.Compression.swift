public import Byte

extension IETF.RFC.`1952`.Header {

    public struct Compression: RawRepresentable, Hashable, Sendable {

        public let rawValue: Byte

        public init(rawValue: Byte) {
            self.rawValue = rawValue
        }
    }
}

extension IETF.RFC.`1952`.Header.Compression {

    public static let unstated = Self(rawValue: Byte(0))

    public static let best = Self(rawValue: Byte(2))

    public static let fastest = Self(rawValue: Byte(4))

    init(_ level: IETF.RFC.`1951`.Level) {
        self =
            switch level {
            case .best: .best
            case .fast, .none: .fastest
            case .balanced: .unstated
            }
    }
}

extension IETF.RFC.`1952`.Header.Compression {

    func write<Output: RangeReplaceableCollection>(into output: inout Output) where Output.Element == Byte {
        output.append(rawValue)
    }
}
