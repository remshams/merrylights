/// Waits until `condition` holds, and says whether it did. It counts looks instead of seconds, because other tests can
/// hold up the main actor for minutes.
func eventually(_ condition: () -> Bool) async throws -> Bool {
    for _ in 0..<100 {
        if condition() { return true }
        // fixed-wait: the pause between two looks
        try await Task.sleep(for: .seconds(0.05))
    }
    return condition()
}
