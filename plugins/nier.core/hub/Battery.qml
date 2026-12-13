pragma Singleton
import Quickshell
import Quickshell.Services.UPower
import QtQuick

Item {
    readonly property bool available: UPower.displayDevice?.isLaptopBattery ?? false
    readonly property real percentage: UPower.displayDevice?.percentage ?? 0
    readonly property var state: UPower.displayDevice?.state ?? null
    readonly property bool charging: state === UPowerDeviceState.Charging
    readonly property bool low: available && percentage <= 0.2
    readonly property string label: available ? Math.round(percentage * 100).toString().padStart(3, "0") + "%" : "AC"
    readonly property string status: !available ? "EXTERNAL" : charging ? "CHARGING" : low ? "LOW" : "NOMINAL"
}
