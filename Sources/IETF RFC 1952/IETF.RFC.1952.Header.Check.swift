extension IETF.RFC.`1952`.Header {

    public enum Check: Hashable, Sendable {

        case unchecked

        case checked
    }
}
