extension IETF.RFC.`1952`.Header.Scan {

    enum Field: Sendable {

        case magic

        case magicEnd

        case method

        case flags

        case modified(IETF.RFC.`1952`.Number<UInt32>)

        case compression

        case system

        case extraLength(IETF.RFC.`1952`.Number<UInt16>)

        case extra(length: UInt16)

        case name

        case comment

        case check(IETF.RFC.`1952`.Number<UInt16>, computed: UInt16)
    }
}
