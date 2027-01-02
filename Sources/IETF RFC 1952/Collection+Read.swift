internal import Byte

extension Swift.Slice<UnsafeBufferPointer<Byte>> {

    mutating func read(
        until body: (UnsafeBufferPointer<Byte>) -> (count: Int, isDone: Bool)
    ) -> Bool {
        while unsafe !isEmpty {
            let step = unsafe body(UnsafeBufferPointer(rebasing: self))
            unsafe self = self.dropFirst(step.count)
            if step.isDone { return true }
        }
        return false
    }
}
