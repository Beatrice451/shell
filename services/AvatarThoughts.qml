pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Hyprland
import Caelestia.Services
import Caelestia.State
import qs.utils
import "scripts/Thoughts.js" as Thoughts

Singleton {
    id: root

    readonly property string period: Thoughts.period(Time.hours)
    readonly property var windows: Hyprland.toplevels.values.map(w => classify(w))
    readonly property bool editorFocused: classify(Hypr.activeToplevel) === "code"
    readonly property bool editorOpen: windows.includes("code")
    readonly property bool music: Players.list.some(player => Thoughts.isMusic(player))
    readonly property string app: Thoughts.appContext(windows, editorFocused, codeGrace.running)
    readonly property string base: Thoughts.context(Pomodoro.running, Pomodoro.mode, app, music, period)

    readonly property string context: Thoughts.combined(base, music, period)
    property int viewers: 0
    property int visibleMs: 0
    property int clicks: 0
    property var reaction: null
    property var protest: null
    property var normal: null
    property string normalContext: ""
    property double rotateAt: 0
    readonly property var thought: protest ?? reaction ?? normal
    property var recent: []
    readonly property bool headset: Thoughts.headphones(Audio.sink?.description ?? "")
    readonly property bool busy: Cpu.percentage > 0.9
    property int lastUptime: -1

    function react(key: string): void {
        if (startup.running)
            return;
        reaction = Thoughts.pick(key, recent);
        recent = [reaction.text, ...recent.slice(0, 2)];
        visibleMs = 10000;
        if (!viewers)
            expiry.restart();
    }

    function click(): void {
        if (silence.running)
            return;
        expiry.stop();
        reaction = null;
        clicks++;
        clickReset.restart();
        protest = Thoughts.poke(clicks);
        if (!protest)
            next();
        else if (clicks >= 7)
            silence.start();
        else
            protestEnd.restart();
    }

    onViewersChanged: {
        if (viewers) {
            expiry.stop();
            const remaining = rotateAt - Date.now();
            if (context !== normalContext || remaining <= 0)
                next();
            else
                scheduleRotation(remaining);
        } else {
            rotation.stop();
            if (reaction)
                expiry.restart();
        }
    }

    onHeadsetChanged: if (headset) react("headset")
    onBusyChanged: {
        if (busy)
            highLoad.restart();
        else
            highLoad.stop();
    }

    Connections {
        target: DualSense
        function onConnectedChanged(): void {
            if (DualSense.connected)
                root.react(DualSense.lowBattery ? "low" : "pad");
        }
        function onLowBatteryChanged(): void {
            if (DualSense.lowBattery)
                root.react("low");
        }
    }

    Connections {
        target: Pomodoro
        function onFinished(phase: string): void {
            if (phase === "focus")
                root.react("done");
        }
    }

    Connections {
        target: PersistentState
        function onDoNotDisturbChanged(): void {
            if (PersistentState.doNotDisturb && !Pomodoro.writingDnd)
                root.react("quiet");
        }
    }

    Connections {
        target: SessionManager
        function onResumed(): void { root.react("wake"); }
    }

    Connections {
        target: Recorder
        function onRunningChanged(): void {
            if (Recorder.running)
                root.react("record");
        }
    }

    Connections {
        target: SysInfo
        function onUptimeSecondsChanged(): void {
            if (root.lastUptime >= 0 && root.lastUptime < 86400 && SysInfo.uptimeSeconds >= 86400)
                root.react("dayUp");
            root.lastUptime = SysInfo.uptimeSeconds;
        }
    }

    Timer { id: startup; interval: 3000; running: true }
    Timer { id: highLoad; interval: 30000; onTriggered: root.react("hot") }
    Timer { id: expiry; interval: 120000; onTriggered: root.reaction = null }
    Timer {
        interval: 250
        repeat: true
        running: root.viewers > 0 && root.reaction !== null && !root.protest
        onTriggered: {
            root.visibleMs -= interval;
            if (root.visibleMs <= 0)
                root.reaction = null;
        }
    }
    Timer { id: clickReset; interval: 1000; onTriggered: root.clicks = 0 }
    Timer { id: protestEnd; interval: 2500; onTriggered: if (!silence.running) root.protest = null }
    Timer { id: silence; interval: 4000; onTriggered: root.protest = null }

    function next(): void {
        const choice = Thoughts.pick(context, recent);
        recent = [choice.text, ...recent.slice(0, 2)];
        normal = choice;
        normalContext = context;
        const delay = 180000 + Math.floor(Math.random() * 120001);
        rotateAt = Date.now() + delay;
        scheduleRotation(delay);
    }

    function scheduleRotation(delay: real): void {
        if (viewers) {
            rotation.interval = Math.min(delay, 300000);
            rotation.restart();
        }
    }

    function classify(window: var): string {
        const info = window?.lastIpcObject;
        const id = info?.class || info?.initialClass || window?.wayland?.appId;
        if (!id)
            return "";
        return Thoughts.windowContext(id, DesktopEntries.heuristicLookup(id)?.categories ?? []);
    }

    Component.onCompleted: {
        lastUptime = SysInfo.uptimeSeconds;
        next();
    }

    onEditorFocusedChanged: {
        if (editorFocused)
            codeGrace.stop();
        else if (editorOpen)
            codeGrace.restart();
    }
    onEditorOpenChanged: {
        if (!editorOpen)
            codeGrace.stop();
    }
    onContextChanged: {
        if (viewers && normal)
            next();
    }

    Timer {
        id: codeGrace

        interval: 5 * 60 * 1000
    }

    Timer {
        id: rotation

        onTriggered: root.next()
    }
}
