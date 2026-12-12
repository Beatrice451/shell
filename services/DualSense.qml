pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Bluetooth
import Quickshell.Io
import Quickshell.Services.UPower
import Caelestia

Singleton {
    id: root

    readonly property string prefix: "ps-controller-battery-"
    readonly property UPowerDevice battery: UPower.devices.values.find(device =>
        device.ready && device.isPresent && device.model === "DualSense Wireless Controller"
        && Bluetooth.devices.values.some(bt => bt.connected
            && device.nativePath.toLowerCase() === prefix + bt.address.toLowerCase())
    ) || null

    readonly property bool connected: battery !== null
    readonly property real percentage: battery?.percentage ?? 0
    readonly property bool charging: battery?.state === UPowerDeviceState.Charging
    readonly property bool lowBattery: connected && percentage <= 0.2
    readonly property string address: battery?.nativePath.slice(prefix.length) ?? ""
    readonly property bool poweringOff: shutdown.running || timeout.running

    function powerOff(): void {
        if (!connected || !address || poweringOff)
            return;

        timeout.start();
        shutdown.exec(["dualsensectl", "-d", address, "power-off"]);
    }

    onConnectedChanged: {
        if (!connected)
            timeout.stop();
    }

    Process {
        id: shutdown

        onExited: code => {
            if (code !== 0 && timeout.running) {
                timeout.stop();
                Toaster.toast("DualSense", "Could not power off controller", "error");
            }
        }
    }

    // Wait for Bluetooth to confirm the disconnect, even after the command exits.
    Timer {
        id: timeout
        interval: 5000
        onTriggered: {
            if (shutdown.running)
                shutdown.kill();
            if (root.connected)
                Toaster.toast("DualSense", "Controller is still connected", "error");
        }
    }
}
