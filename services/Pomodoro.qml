pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import Quickshell
import Quickshell.Io
import Caelestia.Services
import Caelestia.State
import qs.utils

Singleton {
    id: root

    property var settings: ({
        focus: 25, shortBreak: 5, longBreak: 15, sessions: 4,
        autoFocus: true, autoBreak: true, autoDnd: false, sound: true
    })
    property string mode: "focus"
    property int completed: 0
    property bool running: false
    // A completed phase can leave the next one waiting at its full duration.
    property bool waiting: false
    readonly property bool active: running || waiting || remainingMs < durationMs || completed > 0
    property int durationMs: 1500000
    property int remainingMs: 1500000
    readonly property int secondsLeft: Math.ceil(remainingMs / 1000)
    readonly property string timeText: String(Math.floor(secondsLeft / 60)).padStart(2, "0") + ":" + String(secondsLeft % 60).padStart(2, "0")
    readonly property real fraction: remainingMs / durationMs
    property double lastTick: 0
    property var days: ({})
    property string today: dateKey(Date.now())
    readonly property int focusSeconds: Math.floor((days[today]?.ms ?? 0) / 1000)
    readonly property int sessionsToday: days[today]?.count ?? 0
    property bool ownsDnd: false
    property bool writingDnd: false
    signal finished(string phase)

    // If a delayed tick crosses several boundaries, announce only the latest one.
    onFinished: phase => Qt.callLater(root.announce, phase, mode, durationMs / 60000, running)

    // notify-send returns after the notification server has decided whether to show the popup.
    Process {
        id: focusNotice
        onExited: if (dndFallback.running) root.updateDnd()
    }

    Timer {
        id: dndFallback
        interval: 2000
        onTriggered: root.updateDnd()
    }

    function phaseName(phase: string): string {
        return phase === "focus" ? "Focus" : phase === "shortBreak" ? "Short break" : "Long break";
    }

    function announce(previous: string, next: string, minutes: int, started: bool): void {
        const title = phaseName(previous) + " complete";
        const detail = phaseName(next) + " · " + minutes + " min · " + (started ? "Started" : "Ready to start");
        const command = ["notify-send", "-a", "Pomodoro", "-i", "alarm-symbolic",
            "-h", "boolean:suppress-sound:true", title, detail];
        if (dndFallback.running && !focusNotice.running)
            focusNotice.exec(command);
        else
            Quickshell.execDetached(command);

        if (settings.sound)
            Quickshell.execDetached(["pw-play", "--media-role", "Notification", Quickshell.shellPath(`assets/pomodoro/${next}.wav`)]);
    }

    function dateKey(ms: double): string {
        return Qt.formatDate(new Date(ms), "yyyy-MM-dd");
    }

    function valid(key: string, value: var): bool {
        if (!Object.prototype.hasOwnProperty.call(settings, key))
            return false;
        if (typeof settings[key] === "boolean")
            return typeof value === "boolean";
        return Number.isInteger(value) && value >= 1 && value <= (key === "sessions" ? 12 : 180);
    }

    function configure(key: string, value: var): bool {
        if (!valid(key, value))
            return false;
        const idle = !running && remainingMs === durationMs;
        const next = Object.assign({}, settings);
        next[key] = value;
        settings = next;
        // Editing an unstarted phase must not clear its waiting state.
        if (idle && key === mode) {
            durationMs = value * 60000;
            remainingMs = durationMs;
        }
        if (key === "autoDnd")
            updateDnd();
        save();
        return true;
    }

    function updateDnd(): void {
        dndFallback.stop();
        const wanted = running && mode === "focus" && settings.autoDnd;
        if (wanted === PersistentState.doNotDisturb || (!wanted && !ownsDnd))
            return;
        writingDnd = true;
        PersistentState.doNotDisturb = wanted;
        ownsDnd = wanted;
        writingDnd = false;
    }

    Connections {
        target: PersistentState
        function onDoNotDisturbChanged(): void {
            if (!root.writingDnd) {
                dndFallback.stop();
                root.ownsDnd = false;
            }
        }
    }

    Connections {
        target: SessionManager
        function onAboutToSleep(): void {
            root.pause();
        }
    }

    function start(): void {
        if (running)
            return;
        lastTick = Date.now();
        running = true;
        waiting = false;
        updateDnd();
    }

    function pause(): void {
        if (running)
            tick(Date.now());
        running = false;
        updateDnd();
        save();
    }

    function reset(): void {
        select(mode);
    }

    function select(phase: string): void {
        if (!["focus", "shortBreak", "longBreak"].includes(phase))
            return;
        pause();
        waiting = false;
        mode = phase;
        durationMs = settings[mode] * 60000;
        remainingMs = durationMs;
    }

    function stop(): void {
        select("focus");
        completed = 0;
    }

    function skip(): void {
        const wasRunning = running;
        const previous = mode;
        pause();
        if (mode === previous)
            advance(false, wasRunning);
    }

    function advance(natural: bool, resume: bool): void {
        const previous = mode;
        const autoStart = previous === "focus" ? settings.autoBreak : settings.autoFocus;
        waiting = !resume || !autoStart;
        if (previous === "focus" && natural)
            completed++;
        if (previous === "longBreak")
            completed = 0;
        mode = previous === "focus" ? (completed >= settings.sessions ? "longBreak" : "shortBreak") : "focus";
        durationMs = settings[mode] * 60000;
        remainingMs = durationMs;
        running = !waiting;
        if (natural && running && mode === "focus" && settings.autoDnd && !PersistentState.doNotDisturb)
            dndFallback.restart();
        else
            updateDnd();
        save();
        if (natural)
            finished(previous);
    }

    // Split active time at local midnight, including days with a DST change.
    function record(from: double, until: double, complete: bool): void {
        while (from < until) {
            const date = new Date(from);
            const key = dateKey(from);
            const end = Math.min(until, date.setHours(24, 0, 0, 0));
            const day = days[key] ?? { ms: 0, count: 0 };
            days[key] = { ms: day.ms + (end - from), count: day.count + (complete && end === until ? 1 : 0) };
            from = end;
        }
        daysChanged();
    }

    function tick(now: double): void {
        today = dateKey(now);
        if (!running)
            return;
        if (now < lastTick)
            lastTick = now;
        while (running && lastTick < now) {
            const elapsed = Math.min(now - lastTick, remainingMs);
            if (mode === "focus")
                record(lastTick, lastTick + elapsed, elapsed === remainingMs);
            lastTick += elapsed;
            remainingMs -= elapsed;
            if (remainingMs === 0)
                advance(true, true);
        }
    }

    Timer {
        interval: root.running ? 250 : 1000
        repeat: true
        running: true
        onTriggered: root.tick(Date.now())
    }

    Timer {
        interval: 15000
        repeat: true
        running: root.running && root.mode === "focus"
        onTriggered: root.save()
    }

    FileView {
        id: state
        path: Paths.state + "/pomodoro.json"
        atomicWrites: true
        printErrors: false
        onSaveFailed: error => console.warn("Pomodoro save failed", error)
    }

    function save(): void {
        state.setText(JSON.stringify({ settings, days }));
    }

    Component.onCompleted: {
        state.reload();
        state.waitForJob();
        const raw = state.text();
        if (!raw)
            return;
        try {
            const data = JSON.parse(raw);
            const options = Object.assign({}, settings);
            for (const key of Object.keys(options))
                if (valid(key, data.settings?.[key]))
                    options[key] = data.settings[key];
            settings = options;
            durationMs = settings.focus * 60000;
            remainingMs = durationMs;
            if (data.days && typeof data.days === "object" && !Array.isArray(data.days))
                days = data.days;
        } catch (error) {
            console.warn("Invalid Pomodoro data", error);
        }
    }

    Component.onDestruction: {
        running = false;
        updateDnd();
    }

    IpcHandler {
        target: "pomodoro"
        function start(): void { root.start(); }
        function pause(): void { root.pause(); }
        function reset(): void { root.reset(); }
        function stop(): void { root.stop(); }
        function skip(): void { root.skip(); }
        function select(phase: string): void { root.select(phase); }
        function set(key: string, value: string): bool {
            return root.configure(key, value === "true" ? true : value === "false" ? false : Number(value));
        }
        function status(): string {
            return JSON.stringify({
                mode: root.mode, running: root.running, secondsLeft: root.secondsLeft,
                completed: root.completed, focusSeconds: root.focusSeconds,
                sessionsToday: root.sessionsToday, settings: root.settings
            });
        }
    }
}
