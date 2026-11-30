import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.UPower

Item {
  id: root

  property var shell: null
  property string pendingAction: ""

  function syncIdleForPower() {
    pendingAction = UPower.onBattery ? "allow-idle" : "stay-awake"
    if (!toggleProcess.running) runPending()
  }

  function runPending() {
    if (pendingAction === "") return
    toggleProcess.command = ["omarchy-toggle-idle", pendingAction]
    pendingAction = ""
    toggleProcess.running = true
  }

  Process {
    id: toggleProcess
    onExited: {
      if (root.pendingAction !== "") root.runPending()
    }
  }

  Connections {
    target: UPower
    function onOnBatteryChanged() {
      root.syncIdleForPower()
    }
  }

  Component.onCompleted: root.syncIdleForPower()
}
