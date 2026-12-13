pragma Singleton
pragma ComponentBehavior: Bound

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
    // Leave the controller's existing player LEDs alone until the first selection.
    property int playerLeds: -1
    readonly property string desiredPlayer: playerLeds >= 0 && DualSense.address && !DualSense.poweringOff
        ? DualSense.address + " " + playerLeds : ""

    function selectPlayer(value: int): void {
        if (value < 0 || value > 7)
            return;
        playerLeds = value;
        player.retry();
        save.restart();
    }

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
        if (lightbar.exhausted)
            lightbar.retry();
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
            if (root.configured || root.playerLeds >= 0)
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
                root.configured = s.configured !== false;
                if (Number.isInteger(s.playerLeds) && s.playerLeds >= 0 && s.playerLeds <= 7)
                    root.playerLeds = s.playerLeds;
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
            configured: root.configured, playerLeds: root.playerLeds,
            enabled: root.enabled, theme: root.theme, accent: root.accent,
            manual: root.manual.toString(), brightness: root.brightness, history: root.history
        }))
    }

    // A Bluetooth address can appear before the controller finishes initialising.
    // Reapply once after startup, even if the first commands reported success.
    readonly property string device: DualSense.poweringOff ? "" : DualSense.address
    property int session: 0

    function startSession(): void {
        session++;
        restore.stop();
        player.retry();
        lightbar.retry();
        if (device)
            restore.start();
    }

    Component.onCompleted: startSession()
    onDeviceChanged: Qt.callLater(startSession)

    Timer {
        id: restore
        interval: 2500
        onTriggered: {
            player.retry();
            lightbar.retry();
        }
    }

    component LedCommand: Timer {
        required property string name
        required property string request
        required property string errorMessage
        property string applied: ""
        property int failures: 0
        readonly property bool exhausted: failures >= 3
        readonly property bool pending: request !== "" && request !== applied && !running && !exhausted

        function retry(): void {
            stop();
            failures = 0;
            applied = "";
            Qt.callLater(root.flush);
        }

        onRequestChanged: retry()
        onTriggered: root.flush()
    }

    LedCommand {
        id: player
        name: "player-leds"
        request: root.desiredPlayer
        errorMessage: "Could not change player LEDs"
    }

    LedCommand {
        id: lightbar
        name: "lightbar"
        request: root.desired
        errorMessage: "Could not change lightbar"
    }

    // Share one writer and coalesce drag events during the cooldown.
    function flush(): void {
        if (!device || writer.running || cooldown.running)
            return;
        const next = player.pending ? player : lightbar.pending ? lightbar : null;
        if (!next)
            return;
        writer.job = next;
        writer.request = next.request;
        writer.sessionId = session;
        const [address, ...args] = next.request.split(" ");
        cooldown.start();
        writer.exec(["dualsensectl", "-d", address, next.name, ...args]);
    }

    Timer {
        id: cooldown
        interval: 100
        onTriggered: root.flush()
    }

    Process {
        id: writer
        property LedCommand job
        property string request
        property int sessionId
        onExited: code => {
            if (sessionId === root.session && request === job.request) {
                if (code === 0) {
                    job.applied = request;
                    job.failures = 0;
                } else {
                    job.failures++;
                    if (job.exhausted && !restore.running) {
                        Toaster.toast("DualSense", job.errorMessage, "error");
                    } else if (!job.exhausted) {
                        job.interval = 500 * job.failures;
                        job.restart();
                    }
                }
            }
            Qt.callLater(root.flush);
        }
    }
}
