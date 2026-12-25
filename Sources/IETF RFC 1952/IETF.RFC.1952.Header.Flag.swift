extension IETF.RFC.`1952`.Header {

    enum Flag {}
}

extension IETF.RFC.`1952`.Header.Flag {

    static var text: UInt8 { 0x01 }

    static var check: UInt8 { 0x02 }

    static var extra: UInt8 { 0x04 }

    static var name: UInt8 { 0x08 }

    static var comment: UInt8 { 0x10 }

    static var reserved: UInt8 { 0xE0 }
}
