pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Services.UPower

Singleton {
    readonly property UPowerDevice battery: UPower.devices.values.find(device =>
        device.ready && device.isPresent && device.model === "DualSense Wireless Controller"
        && Bluetooth.devices.values.some(bt => bt.connected
            && device.nativePath.toLowerCase() === "ps-controller-battery-" + bt.address.toLowerCase())
    ) || null

    readonly property bool connected: battery !== null
    readonly property real percentage: battery?.percentage ?? 0
    readonly property bool charging: battery?.state === UPowerDeviceState.Charging
    readonly property bool lowBattery: connected && percentage <= 0.2
}
