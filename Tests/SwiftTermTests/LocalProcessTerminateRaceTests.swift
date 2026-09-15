//
//  LocalProcessTerminateRaceTests.swift
//
//  Regression stress test: terminate() racing the DispatchIO read handler.
//
//  The read handler re-arms the next read with `io?.read(...)` on the
//  DispatchIO handler thread while terminate() closes the channel and stores
//  nil from another thread. Without serialized access the handler could load
//  the channel pointer, terminate() could drop the last strong reference, and
//  the handler's retain then trapped inside libdispatch with
//  "API MISUSE: Resurrection of an object" (rai 0.1.60, thread
//  com.apple.libdispatch-io.opq). The window is a few instructions wide, so
//  this test cannot reproduce the trap on demand; it exercises the racing
//  path under contention and guards against the lock introducing a deadlock.
//
#if os(macOS)
import Foundation
import Testing

@testable import SwiftTerm

struct LocalProcessTerminateRaceTests {
    final class Sink: LocalProcessDelegate {
        func processTerminated(_ source: LocalProcess, exitCode: Int32?) {}
        func dataReceived(slice: ArraySlice<UInt8>) {}
        func getWindowSize() -> winsize {
            winsize(ws_row: 24, ws_col: 80, ws_xpixel: 0, ws_ypixel: 0)
        }
    }

    @Test func terminateWhileChildFloodsOutput() {
        let sink = Sink()
        // A non-main delivery queue selects the synchronous delegate path,
        // the one the crash report shows.
        let queue = DispatchQueue(label: "swiftterm.test.terminal-output", qos: .userInitiated)
        let workers = 8
        let iterations = 300
        let group = DispatchGroup()

        for worker in 0..<workers {
            group.enter()
            let thread = Thread {
                defer { group.leave() }
                for iteration in 0..<iterations {
                    let process = LocalProcess(delegate: sink, dispatchQueue: queue)
                    process.startProcess(executable: "/usr/bin/yes", args: [])
                    let pid = process.shellPid
                    guard pid > 0 else { continue }
                    // Vary the delay so terminate() lands at different points
                    // of the read/deliver/re-arm cycle.
                    usleep(UInt32((iteration + worker) % 5) * 200)
                    process.terminate()
                    // Children spawned under `swift test` inherit an ignored
                    // SIGTERM, and concurrently forked siblings hold each
                    // other's PTY masters open, so `yes` would block forever
                    // on a full PTY. Reap with SIGKILL; terminate() has
                    // already done the work under test.
                    kill(pid, SIGKILL)
                    var status: Int32 = 0
                    while waitpid(pid, &status, 0) == -1 && errno == EINTR {}
                }
            }
            thread.name = "swiftterm.test.terminate-race-\(worker)"
            thread.start()
        }

        #expect(group.wait(timeout: .now() + 60) == .success)
    }
}
#endif
