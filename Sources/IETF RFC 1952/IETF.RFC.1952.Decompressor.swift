public import Byte
internal import CRC
public import Cardinal
public import IETF_RFC_1951

extension IETF.RFC.`1952` {

    public struct Decompressor: Sendable {

        public private(set) var header: Header?
        private var step = Step.header(Header.Scan())
        private var checksum = CRC<UInt32>(.v42)
        private var count: UInt32 = 0
        private var isFirst = true

        public init() {}
    }
}

extension IETF.RFC.`1952`.Decompressor {

    private enum Step {

        case header(IETF.RFC.`1952`.Header.Scan)

        case content(IETF.RFC.`1951`.Decompressor)

        case checksum(IETF.RFC.`1952`.Number<UInt32>)

        case length(IETF.RFC.`1952`.Number<UInt32>)

        case ended

        case failed(IETF.RFC.`1952`.Error)
    }

    public var isFinished: Bool {
        status == .finished
    }

    public var status: IETF.RFC.`1951`.Decompressor.Status {
        switch step {
        case .ended: .finished
        case .content(let inflate): inflate.status == .outputWaiting ? .outputWaiting : .needsInput
        case .header, .checksum, .length, .failed: .needsInput
        }
    }

    @discardableResult
    public mutating func update<Input, Output>(
        _ input: Input,
        into output: inout Output
    ) throws(IETF.RFC.`1952`.Error) -> Input.Index
    where
        Input: Swift::Collection,
        Input.Element == Byte,
        Output: RangeReplaceableCollection,
        Output.Element == Byte
    {
        try update(input, into: &output, maximum: .max)
    }

    @discardableResult
    public mutating func update<Input, Output>(
        _ input: Input,
        into output: inout Output,
        maximum: Cardinal
    ) throws(IETF.RFC.`1952`.Error) -> Input.Index
    where
        Input: Swift::Collection,
        Input.Element == Byte,
        Output: RangeReplaceableCollection,
        Output.Element == Byte
    {
        var rest = input[input.startIndex...]
        try take(from: &rest, into: &output, maximum: maximum)
        return rest.startIndex
    }

    mutating func take<Input, Output>(
        from rest: inout Input,
        into output: inout Output,
        maximum: Cardinal
    ) throws(IETF.RFC.`1952`.Error)
    where
        Input: Swift::Collection,
        Input.SubSequence == Input,
        Input.Element == Byte,
        Output: RangeReplaceableCollection,
        Output.Element == Byte
    {
        if case .ended = step, rest.first == IETF.RFC.`1952`.magic.first {
            startMember()
        }
        do throws(IETF.RFC.`1952`.Error) {
            while try advance(&rest, into: &output, maximum: maximum) {}
        } catch {
            step = .failed(error)
            throw error
        }
    }

    public func finish() throws(IETF.RFC.`1952`.Error) {
        switch step {
        case .ended: return
        case .failed(let error): throw error
        case .header(let scan): throw isFirst || scan.isRecognized ? .truncated : .trailing
        case .content, .checksum, .length: throw .truncated
        }
    }

    private mutating func startMember() {
        header = nil
        step = .header(IETF.RFC.`1952`.Header.Scan())
        checksum = CRC<UInt32>(.v42)
        count = 0
        isFirst = false
    }

    private mutating func advance<Input, Output>(
        _ rest: inout Input,
        into output: inout Output,
        maximum: Cardinal
    ) throws(IETF.RFC.`1952`.Error) -> Bool
    where
        Input: Swift::Collection,
        Input.SubSequence == Input,
        Input.Element == Byte,
        Output: RangeReplaceableCollection,
        Output.Element == Byte
    {
        switch step {
        case .header(var scan):
            let isWhole: Bool
            do throws(IETF.RFC.`1952`.Error) {
                isWhole = try scan.take(from: &rest)
            } catch {
                if case .magic = error, !isFirst { throw .trailing }
                throw error
            }
            guard isWhole else {
                step = .header(scan)
                return false
            }
            header = scan.header
            step = .content(IETF.RFC.`1951`.Decompressor())

        case .content(var inflate):
            step = .checksum(IETF.RFC.`1952`.Number())
            try read(&inflate, from: &rest, into: &output, maximum: maximum)
            guard inflate.isFinished else {
                step = .content(inflate)
                return false
            }

        case .checksum(var number):
            guard let stated = number.take(from: &rest) else {
                step = .checksum(number)
                return false
            }
            guard stated == checksum.value else { throw .checksum }
            step = .length(IETF.RFC.`1952`.Number())

        case .length(var number):
            guard let stated = number.take(from: &rest) else {
                step = .length(number)
                return false
            }
            guard stated == count else { throw .length }
            step = .ended

        case .ended:
            return false

        case .failed(let error):
            throw error
        }
        return true
    }

    private mutating func read<Input, Output>(
        _ inflate: inout IETF.RFC.`1951`.Decompressor,
        from rest: inout Input,
        into output: inout Output,
        maximum: Cardinal
    ) throws(IETF.RFC.`1952`.Error)
    where
        Input: Swift::Collection,
        Input.SubSequence == Input,
        Input.Element == Byte,
        Output: RangeReplaceableCollection,
        Output.Element == Byte
    {
        let known = output.count
        do throws(IETF.RFC.`1951`.Error) {
            rest = rest[try inflate.update(rest, into: &output, maximum: maximum)...]
        } catch {
            throw .deflate(error)
        }
        let handed = output.dropFirst(known)
        checksum.take(handed)
        count &+= UInt32(truncatingIfNeeded: handed.count)
    }
}
