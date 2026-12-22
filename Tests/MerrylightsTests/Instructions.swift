import Darwin

/// Instructions the CPU runs on this thread while `work` runs.
///
/// Unlike seconds, the count of plain code stays within three percent when the Mac is busy, so a test can hold it to a
/// fixed limit. Only this thread counts. Metal's own threads poll while they wait for the GPU, and how much they poll
/// depends on what else the Mac does: the count of the whole process moved by half in either direction with the load.
func instructions(_ work: () -> Void) -> Double {
    let before = instructionsSoFar()
    work()
    // A counter that stops between the two reads gives 0 instead of a crash.
    let after = instructionsSoFar()
    return after > before ? Double(after - before) : 0
}

/// True on GitHub's Macs. A virtual Mac doesn't count instructions. Not derived from a count of zero, because on a real
/// Mac that means that a test measures nothing.
let isVirtualMac: Bool = {
    var present: Int32 = 0
    var size = MemoryLayout<Int32>.size
    return sysctlbyname("kern.hv_vmm_present", &present, &size, nil, 0) == 0 && present != 0
}()

/// Fills the instructions and the cycles of the calling thread. Type 1 asks for both. Not in the SDK's headers.
@_silgen_name("thread_selfcounts")
private func threadSelfCounts(_ type: Int32, _ counts: UnsafeMutableRawPointer, _ size: Int) -> Int32

/// Zero when the Mac doesn't count, which `PerformanceTests` notices on a real Mac.
private func instructionsSoFar() -> UInt64 {
    var counts: (instructions: UInt64, cycles: UInt64) = (0, 0)
    let failed = withUnsafeMutableBytes(of: &counts) { threadSelfCounts(1, $0.baseAddress!, $0.count) } != 0
    return failed ? 0 : counts.instructions
}
