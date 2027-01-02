internal import Binary
public import Byte
internal import CRC
public import IETF_RFC_1951
internal import Standard_Library_Extensions

extension IETF.RFC.`1952` {

    public struct Compressor: Sendable {

        private var deflate: IETF.RFC.`1951`.Compressor
        private var checksum = CRC<UInt32>(.v42)
        private var count: UInt32 = 0
        private var header: Header?
        private let level: IETF.RFC.`1951`.Level

        public init(
            level: IETF.RFC.`1951`.Level = .balanced,
            window: IETF.RFC.`1951`.Window = .largest,
            header: Header = Header()
        ) {
            deflate = IETF.RFC.`1951`.Compressor(level: level, window: window)
            self.header = header
            self.level = level
        }
    }
}

extension IETF.RFC.`1952`.Compressor {

    public mutating func update<Input, Output>(_ input: Input, into output: inout Output)
    where
        Input: Swift::Collection,
        Input.Element == Byte,
        Output: RangeReplaceableCollection,
        Output.Element == Byte
    {
        writeHeader(into: &output)
        unsafe input.withUnsafeBufferPointer { bytes in
            unsafe checksum.update(bytes)
            count &+= UInt32(truncatingIfNeeded: bytes.count)
            unsafe deflate.update(bytes, into: &output)
        }
    }

    public mutating func flush<Output>(into output: inout Output)
    where Output: RangeReplaceableCollection, Output.Element == Byte {
        writeHeader(into: &output)
        deflate.flush(into: &output)
    }

    public consuming func finish<Output>(into output: inout Output)
    where Output: RangeReplaceableCollection, Output.Element == Byte {
        writeHeader(into: &output)
        deflate.finish(into: &output)
        checksum.value.bytes(into: &output, endianness: .little)
        count.bytes(into: &output, endianness: .little)
    }

    private mutating func writeHeader<Output>(into output: inout Output)
    where Output: RangeReplaceableCollection, Output.Element == Byte {
        header?.write(level: level, into: &output)
        header = nil
    }
}
