pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Caelestia
import qs.services
import qs.utils

Singleton {
    id: root

    property bool configured: false
    property bool enabled: true
    property bool theme: false
    property int accent: 0
    property color manual: "#8070ff"
    property real brightness: 0.75
    property var history: []

    readonly property list<color> accents: [Colours.palette.m3primary, Colours.palette.m3secondary, Colours.palette.m3tertiary]
    readonly property color selected: theme ? accents[accent] : manual
    readonly property string desired: {
        if (!configured || !DualSense.address || DualSense.poweringOff)
            return "";
        const c = selected;
        const args = enabled ? [c.r, c.g, c.b, brightness].map(v => Math.round(v * 255)).join(" ") : "off";
        return DualSense.address + " " + args;
    }

    function changed(): void {
        configured = true;
        if (failed) {
            failed = false;
            sent = "";
            Qt.callLater(flush);
        }
        save.restart();
    }

    function choose(c: color, finalChoice: bool): void {
        manual = c;
        if (finalChoice) {
            const hex = c.toString();
            history = [hex, ...history.filter(item => item !== hex)].slice(0, 6);
        }
        changed();
    }

    FileView {
        id: state
        path: Paths.state + "/dualsense-lightbar.json"
        printErrors: false
        atomicWrites: true
        onLoaded: {
            if (root.configured)
                return;
            try {
                const s = JSON.parse(text());
                const valid = hex => /^#[0-9a-f]{6}$/i.test(hex);
                if (!valid(s.manual) || ![0, 1, 2].includes(s.accent) || !Number.isFinite(s.brightness)
                    || typeof s.enabled !== "boolean" || typeof s.theme !== "boolean" || !Array.isArray(s.history))
                    return;
                root.enabled = s.enabled;
                root.theme = s.theme;
                root.accent = s.accent;
                root.manual = s.manual;
                root.brightness = Math.max(0, Math.min(1, s.brightness));
                root.history = s.history.filter(valid).slice(0, 6);
                root.configured = true;
            } catch (e) {
                console.warn("Invalid DualSense lightbar settings", e);
            }
        }
        onSaveFailed: Toaster.toast("DualSense", "Could not save lightbar settings", "error")
    }

    Timer {
        id: save
        interval: 300
        onTriggered: state.setText(JSON.stringify({
            enabled: root.enabled, theme: root.theme, accent: root.accent,
            manual: root.manual.toString(), brightness: root.brightness, history: root.history
        }))
    }

    // One command in flight. Coalesce drag events and send the latest value after cooldown.
    property bool failed: false
    property string sent: ""
    onDesiredChanged: {
        if (!desired)
            sent = "";
        else
            Qt.callLater(flush);
    }

    function flush(): void {
        if (!desired || desired === sent || writer.running || cooldown.running)
            return;
        failed = false;
        sent = desired;
        const [address, ...args] = sent.split(" ");
        cooldown.start();
        writer.exec(["dualsensectl", "-d", address, "lightbar", ...args]);
    }

    Timer {
        id: cooldown
        interval: 100
        onTriggered: root.flush()
    }

    Process {
        id: writer
        onExited: code => {
            if (code !== 0 && root.desired && root.sent === root.desired) {
                root.failed = true;
                Toaster.toast("DualSense", "Could not change lightbar", "error");
                return;
            }
            Qt.callLater(root.flush);
        }
    }
}
