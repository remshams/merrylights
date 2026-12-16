import Darwin

/// Instructions the CPU runs for this process while `work` runs.
///
/// Unlike seconds, the count stays within a few percent when the Mac is busy, so a test can hold it to a fixed limit.
func instructions(_ work: () -> Void) -> Double {
    let before = instructionsSoFar()
    work()
    return Double(instructionsSoFar() - before)
}

private func instructionsSoFar() -> UInt64 {
    var usage = rusage_info_v4()
    withUnsafeMutablePointer(to: &usage) { pointer in
        pointer.withMemoryRebound(to: rusage_info_t?.self, capacity: 1) {
            _ = proc_pid_rusage(getpid(), RUSAGE_INFO_V4, $0)
        }
    }
    return usage.ri_instructions
}
