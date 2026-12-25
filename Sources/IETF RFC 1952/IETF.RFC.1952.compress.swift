public import Byte
public import IETF_RFC_1951

extension IETF.RFC.`1952` {

    public static func compress<Input, Output>(
        _ input: Input,
        into output: inout Output,
        level: IETF.RFC.`1951`.Level = .balanced,
        window: IETF.RFC.`1951`.Window = .largest,
        header: Header = Header()
    )
    where
        Input: Swift::Collection,
        Input.Element == Byte,
        Output: RangeReplaceableCollection,
        Output.Element == Byte
    {
        var compressor = Compressor(level: level, window: window, header: header)
        compressor.update(input, into: &output)
        compressor.finish(into: &output)
    }

    public static func compress<Bytes>(
        _ input: Bytes,
        level: IETF.RFC.`1951`.Level = .balanced,
        window: IETF.RFC.`1951`.Window = .largest,
        header: Header = Header()
    ) -> [Byte] where Bytes: Swift::Collection, Bytes.Element == Byte {
        var output: [Byte] = []
        compress(input, into: &output, level: level, window: window, header: header)
        return output
    }
}
