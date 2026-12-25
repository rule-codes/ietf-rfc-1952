extension IETF.RFC.`1952`.Header.Scan {

    enum Field: Hashable, Sendable {

        case fixed

        case extraLength(end: Int)

        case extra(end: Int)

        case name

        case comment

        case check(end: Int)

        case whole
    }
}
