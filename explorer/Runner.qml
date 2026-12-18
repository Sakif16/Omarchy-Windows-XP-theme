import QtQuick
import Quickshell.Io

// Runs one command (an argv array, never a shell string built from file
// names) and calls back once with (exitCode, stdout, stderr), then destroys
// itself. Created by Explorer.run().
Process {
  id: proc

  property var callback: null
  property bool exitedSeen: false
  property int exitCodeSeen: 0
  property bool outDone: false
  property bool errDone: false
  property bool delivered: false

  stdout: StdioCollector {
    id: out
    onStreamFinished: { proc.outDone = true; proc.deliver() }
  }
  stderr: StdioCollector {
    id: err
    onStreamFinished: { proc.errDone = true; proc.deliver() }
  }

  onExited: function(exitCode) {
    proc.exitCodeSeen = exitCode
    proc.exitedSeen = true
    proc.deliver()
  }

  // Exit is reported before or after the output closes depending on timing;
  // deliver once all three have happened, or shortly after exit at worst.
  function deliver() {
    if (proc.delivered || !proc.exitedSeen) return
    if (!(proc.outDone && proc.errDone)) { settle.restart(); return }
    proc.finish()
  }
  function finish() {
    if (proc.delivered) return
    proc.delivered = true
    var cb = proc.callback
    var code = proc.exitCodeSeen
    var o = out.text
    var e = err.text
    proc.callback = null
    if (typeof cb === "function") {
      try { cb(code, o, e) } catch (error) { console.warn("lunaxp-explorer: callback failed:", error) }
    }
    proc.destroy()
  }
  property Timer settle: Timer { interval: 250; onTriggered: proc.finish() }
}
