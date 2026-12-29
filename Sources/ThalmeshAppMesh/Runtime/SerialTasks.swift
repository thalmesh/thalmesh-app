/// Runs async work one piece after the other, in the order it was handed in, each piece starting when the
/// previous one has ended.
@MainActor
final class SerialTasks {
    private var tail: Task<Void, Never>?

    /// Returns when `work` has run, after everything handed in before it.
    func run(_ work: @escaping @MainActor () async -> Void) async {
        let previous = tail
        let task = Task { @MainActor in
            await previous?.value
            await work()
        }
        tail = task
        await task.value
    }
}
