import QtQuick
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui

BarWidget {
  id: root
  moduleName: "nier.sysstats"
  implicitWidth: vertical ? 0 : row.implicitWidth
  implicitHeight: barSize
  visible: !vertical

  property real prevTotal: 0
  property real prevIdle: 0
  property int cpuPercent: 0
  property real memUsedGiB: 0
  property real memTotalGiB: 0
  // "on", "off" (asleep, and not woken to be asked) or "none" (no NVIDIA chip).
  property string gpuState: "none"
  property int gpuPercent: 0
  property real vramUsedGiB: 0
  property real vramTotalGiB: 0

  readonly property real memShare: memTotalGiB > 0 ? memUsedGiB / memTotalGiB : 0
  readonly property bool gpuOn: gpuState === "on"
  readonly property real vramShare: gpuOn && vramTotalGiB > 0 ? vramUsedGiB / vramTotalGiB : 0

  Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  function parse(line) {
    var f = String(line || "").trim().split(/\s+/)
    if (f.length < 4) return
    var total = Number(f[0]), idle = Number(f[1])
    if (root.prevTotal > 0 && total > root.prevTotal) {
      var busy = 1 - (idle - root.prevIdle) / (total - root.prevTotal)
      root.cpuPercent = Math.max(0, Math.min(100, Math.round(busy * 100)))
    }
    root.prevTotal = total
    root.prevIdle = idle
    root.memUsedGiB = (Number(f[2]) || 0) / 1048576
    root.memTotalGiB = (Number(f[3]) || 0) / 1048576
    root.gpuState = ["on", "off"].indexOf(f[4]) !== -1 ? f[4] : "none"
    root.gpuPercent = Math.max(0, Math.min(100, Math.round(Number(f[5]) || 0)))
    root.vramUsedGiB = (Number(f[6]) || 0) / 1024
    root.vramTotalGiB = (Number(f[7]) || 0) / 1024
  }

  readonly property string tip: strings.t("tooltip")
      .arg(root.cpuPercent)
      .arg(Commons.I18n.formatNumber(root.memUsedGiB, 1))
      .arg(Commons.I18n.formatNumber(root.memTotalGiB, 1))
  readonly property string gpuTip: root.gpuOn
      ? strings.t("tooltipGpu")
          .arg(root.gpuPercent)
          .arg(Commons.I18n.formatNumber(root.vramUsedGiB, 1))
          .arg(Commons.I18n.formatNumber(root.vramTotalGiB, 1))
      : strings.t("tooltipGpuOff")

  Process {
    id: statsProc
    command: [Qt.resolvedUrl("stats.sh").toString().replace(/^file:\/\//, "")]
    stdout: StdioCollector {
      onStreamFinished: root.parse(this.text)
    }
  }

  Timer {
    interval: 3000
    running: root.visible
    repeat: true
    triggeredOnStart: true
    onTriggered: if (!statsProc.running) statsProc.running = true
  }

  function openMonitor() {
    if (root.bar) root.bar.run("xdg-terminal-exec btop")
  }

  Row {
    id: row
    anchors.verticalCenter: parent.verticalCenter

    NierLabel {
      bar: root.bar
      bullet: true
      text: strings.t("cpu")
      secondaryText: root.cpuPercent + "%"
      secondaryWidthRef: "100%"
      meter: root.cpuPercent / 100
      alert: root.cpuPercent >= 90
      tooltipText: root.tip
      onPressed: root.openMonitor()
    }
    NierLabel {
      bar: root.bar
      text: strings.t("mem")
      secondaryText: Math.round(root.memShare * 100) + "%"
      secondaryWidthRef: "100%"
      meter: root.memShare
      alert: root.memShare >= 0.9
      tooltipText: root.tip
      onPressed: root.openMonitor()
    }
    NierLabel {
      visible: root.gpuState !== "none"
      bar: root.bar
      text: strings.t("gpu")
      secondaryText: root.gpuOn ? root.gpuPercent + "%" : "--"
      secondaryWidthRef: "100%"
      meter: root.gpuOn ? root.gpuPercent / 100 : 0
      dimmed: !root.gpuOn
      alert: root.gpuOn && root.gpuPercent >= 90
      tooltipText: root.gpuTip
      onPressed: root.openMonitor()
    }
    NierLabel {
      visible: root.gpuState !== "none"
      bar: root.bar
      text: strings.t("vram")
      secondaryText: root.gpuOn ? Math.round(root.vramShare * 100) + "%" : "--"
      secondaryWidthRef: "100%"
      meter: root.vramShare
      dimmed: !root.gpuOn
      alert: root.vramShare >= 0.9
      tooltipText: root.gpuTip
      onPressed: root.openMonitor()
    }
  }
}
