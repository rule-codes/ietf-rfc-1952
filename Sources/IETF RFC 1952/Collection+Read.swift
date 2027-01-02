internal import Byte

extension Swift.Collection where Element == Byte, SubSequence == Self {

    mutating func read(
        until body: (UnsafeBufferPointer<Byte>) -> (count: Int, isDone: Bool)
    ) -> Bool {
        while !isEmpty {
            let step =
                withContiguousStorageIfAvailable(body)
                ?? [Byte](prefix(64)).withUnsafeBufferPointer(body)
            self = dropFirst(step.count)
            if step.isDone { return true }
        }
        return false
    }
}
