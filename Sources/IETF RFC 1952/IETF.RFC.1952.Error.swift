public import Byte
public import Cardinal
public import IETF_RFC_1951

extension IETF.RFC.`1952` {

    public enum Error: Swift::Error, Hashable {

        case magic

        case method(_ value: Byte)

        case flags(_ value: Byte)

        case headerChecksum

        case checksum

        case length

        case truncated

        case trailing

        case oversized(maximum: Cardinal)

        case deflate(IETF.RFC.`1951`.Error)
    }
}

extension IETF.RFC.`1952`.Error: CustomStringConvertible {
    public var description: String {
        switch self {
        case .magic: "Input is no gzip member"
        case .method(let value): "Unknown compression method: \(value) (expected 8 for DEFLATE)"
        case .flags(let value): "Reserved flags are set: \(value)"
        case .headerChecksum: "Header checksum does not match"
        case .checksum: "CRC-32 does not match the content"
        case .length: "Length does not match the content"
        case .truncated: "Input ends before the member does"
        case .trailing: "Input goes on after the last member"
        case .oversized(let maximum): "Content is longer than \(maximum) bytes"
        case .deflate(let error): "DEFLATE error: \(error)"
        }
    }
}
