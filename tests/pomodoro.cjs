// Run with node --test tests/pomodoro.cjs. No shell, IPC, sound or state files.
const {test} = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const vm = require("node:vm");

const source = fs.readFileSync(__dirname + "/../services/Pomodoro.qml", "utf8");
// Exercise the service's top-level JS methods without importing Quickshell.
const methods = [...source.matchAll(/^    function \w+\(.*?^    }/gms)]
    .map(([body]) => body.replace(/: (bool|int|double|string|var|void)\b/g, ""))
    .join("\n");

function timer() {
    const commands = [];
    let now = new Date(2026, 11, 19, 10).getTime();
    const t = {
        settings: {focus: 25, shortBreak: 5, longBreak: 15, sessions: 4, autoBreak: true, autoFocus: true, autoDnd: false, sound: true},
        mode: "focus", running: false, waiting: false, completed: 0,
        durationMs: 1500000, remainingMs: 1500000, days: {}, daysChanged() {},
        ownsDnd: false, writingDnd: false, PersistentState: {doNotDisturb: false},
        dndFallback: {restart() { this.running = true; }, stop() { this.running = false; }},
        focusNotice: {exec(command) { commands.push(command); }},
        state: {setText() {}},
        Quickshell: {shellPath: path => path, execDetached: command => commands.push(command)},
        Qt: {
            formatDate: d => [d.getFullYear(), d.getMonth() + 1, d.getDate()].join("-"),
            callLater: (fn, ...args) => t.pending = () => fn(...args)
        },
        Date: class extends Date { static now() { return now; } },
        elapse(ms) { now += ms; this.tick(now); },
        flush() {
            this.pending?.();
            this.pending = null;
            return commands.splice(0);
        }
    };
    t.root = t;
    vm.runInNewContext(methods + "\nfinished = " + source.match(/onFinished: (.*)/)[1], t);
    return t;
}

test("four focus sessions, three short breaks and a long break repeat", () => {
    const t = timer();
    t.start();
    for (let cycle = 1; cycle <= 2; cycle++) {
        for (let n = 1; n <= 4; n++) {
            t.elapse(25 * 60000);
            assert.equal(t.mode, n === 4 ? "longBreak" : "shortBreak");
            assert.equal(t.completed, n);
            assert.equal(t.flush()[1].at(-1), "assets/pomodoro/" + t.mode + ".wav");
            t.elapse((n === 4 ? 15 : 5) * 60000);
            assert.equal(t.mode, "focus");
            assert.equal(t.flush()[1].at(-1), "assets/pomodoro/focus.wav");
        }
        assert.equal(t.completed, 0);
        assert.equal(t.days[t.today].ms, cycle * 100 * 60000);
        assert.equal(t.days[t.today].count, cycle * 4);
    }
});

test("pause excludes elapsed time, skip and reset stay silent", () => {
    const t = timer();
    t.start();
    t.elapse(1234);
    t.pause();
    t.elapse(3600000);
    t.start();
    t.elapse(765);
    t.skip();
    t.reset();
    t.stop();
    assert.equal(t.days[t.today].ms, 1999);
    assert.equal(t.days[t.today].count, 0);
    assert.equal(t.running, false);
    assert.equal(t.flush().length, 0);
});

test("changing a waiting phase preserves the Bar start action", () => {
    const t = timer();
    t.configure("autoFocus", false);
    t.select("longBreak");
    t.start();
    t.elapse(t.durationMs);
    assert.equal(t.waiting, true);
    t.configure("focus", 40);
    assert.equal(t.remainingMs, 40 * 60000);
    assert.equal(t.waiting, true);
    t.start();
    t.elapse(1000);
    t.configure("focus", 10);
    assert.equal(t.remainingMs, 40 * 60000 - 1000);
    t.stop();
    assert.equal(t.remainingMs, 10 * 60000);
});

test("split focus at local midnight and count completion once", () => {
    const t = timer();
    t.elapse(14 * 3600000 - 30000);
    t.configure("focus", 1);
    t.start();
    t.elapse(60000);
    assert.equal(t.days["2026-12-19"].ms, 30000);
    assert.equal(t.days["2026-12-19"].count, 0);
    assert.equal(t.days["2026-12-20"].ms, 30000);
    assert.equal(t.days["2026-12-20"].count, 1);
});

test("mute keeps the notification and auto DND waits for delivery", () => {
    const t = timer();
    t.configure("sound", false);
    t.configure("autoDnd", true);
    t.select("shortBreak");
    t.start();
    t.elapse(t.durationMs);
    const commands = t.flush();
    assert.equal(commands.length, 1);
    assert.equal(commands[0][0], "notify-send");
    assert.equal(t.PersistentState.doNotDisturb, false);
    assert.equal(t.dndFallback.running, true);
    vm.runInNewContext(source.match(/onExited: (.*)/)[1], t);
    assert.equal(t.PersistentState.doNotDisturb, true);
    t.pause();
    assert.equal(t.PersistentState.doNotDisturb, false);
    t.PersistentState.doNotDisturb = true;
    t.start();
    t.stop();
    assert.equal(t.PersistentState.doNotDisturb, true);
});

test("invalid settings are rejected", () => {
    const t = timer();
    for (const [k,v] of [["focus",0], ["longBreak",181], ["sessions",13], ["sessions",1.5], ["sound",1], ["unknown",true]])
        assert.equal(t.configure(k,v), false);
});

test("late ticks only announce the most recent phase", () => {
    const t = timer();
    t.start();
    t.elapse(130 * 60000 + 1250);
    const commands = t.flush();
    assert.equal(commands.length, 2);
    assert.equal(commands[1].at(-1), "assets/pomodoro/focus.wav");
    assert.equal(t.remainingMs, 1500000 - 1250);
    assert.equal(t.days[t.today].ms, 6001250);
});

test("pause before notification delivery cancels pending DND", () => {
    const t = timer();
    t.configure("autoDnd", true);
    t.select("longBreak");
    t.start();
    t.elapse(t.durationMs);
    t.flush();
    t.pause();
    vm.runInNewContext(source.match(/onExited: (.*)/)[1], t);
    assert.equal(t.PersistentState.doNotDisturb, false);
});

test("Bar and Dashboard labels at minute boundaries and at the duration limit", () => {
    const indicator = fs.readFileSync(__dirname + "/../modules/bar/components/PomodoroIndicator.qml", "utf8");
    const compact = indicator.match(/text: (root.seconds .*)/)[1];
    const full = source.match(/readonly property string timeText: (.*)/)[1];
    for (const [seconds, bar, card] of [[10800, "180", "180:00"], [61, "2", "01:01"],
        [60, "1", "01:00"], [59, "59s", "00:59"], [1, "1s", "00:01"]]) {
        assert.equal(vm.runInNewContext(compact, {root: {seconds}}), bar);
        assert.equal(vm.runInNewContext(full, {secondsLeft: seconds}), card);
    }
});
