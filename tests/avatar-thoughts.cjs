const {test} = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const vm = require("node:vm");

const source = fs.readFileSync(__dirname + "/../services/scripts/Thoughts.js", "utf8");
const {period, pick, groups, windowContext, appContext, isMusic, context, combined, poke, headphones} = vm.runInNewContext(source + "\n({period, pick, groups, windowContext, appContext, isMusic, context, combined, poke, headphones})");

test("local time periods include both sides of midnight", () => {
    const expected = [
        [0, "night"], [2, "late"], [6, "morning"], [10, "day"],
        [17, "evening"], [22, "night"]
    ];
    for (let hour = 0; hour < 24; hour++)
        assert.equal(period(hour), expected.findLast(([start]) => hour >= start)[1]);
});

test("each pool can skip the last three thoughts", () => {
    for (const [name, [icon, phrases]] of Object.entries(groups)) {
        const recent = [];
        for (let i = 0; i < 12; i++) {
            const choice = pick(name, recent, () => 0.3);
            assert.equal(choice.icon, icon);
            assert.ok(phrases.includes(choice.text));
            assert.ok(!recent.includes(choice.text));
            recent.unshift(choice.text);
            recent.length = Math.min(3, recent.length);
        }
    }
});

test("idle thoughts mix into any time period", () => {
    for (let hour = 0; hour < 24; hour++) {
        const choice = pick(period(hour), [], () => 0.29);
        assert.ok(groups.idle[1].includes(choice.text));
    }
});

test("games and IDEs use window class or desktop category, excluding launchers", () => {
    for (const id of ["steam_app_427520", "Factorio", "AtomicHeart-Win64-Shipping.exe"])
        assert.equal(windowContext(id, []), "game");
    assert.equal(windowContext("unknown", ["Game"]), "game");
    assert.equal(windowContext("steam", ["Game"]), "");
    for (const id of ["Code", "jetbrains-idea", "dev.zed.Zed"])
        assert.equal(windowContext(id, []), "code");
    assert.equal(windowContext("unknown", ["IDE"]), "code");
    assert.equal(windowContext("kitty", ["Development"]), "");
});

test("music requires playback and a music source", () => {
    const browser = url => ({identity: "Firefox", isPlaying: true, metadata: {"xesam:url": url}});
    assert.equal(isMusic(null), false);
    assert.equal(isMusic({identity: "Spotify", isPlaying: false}), false);
    assert.equal(isMusic({identity: "Spotify", isPlaying: true}), true);
    assert.equal(isMusic(browser("https://www.youtube.com/watch?v=1")), false);
    assert.equal(isMusic(browser("https://music.youtube.com/watch?v=1")), true);
    assert.equal(isMusic(browser("file:///song.flac")), true);
});

test("running phases override windows, music and time, paused phases yield", () => {
    for (const mode of ["focus", "shortBreak", "longBreak"])
        assert.equal(context(true, mode, "game", true, "late"), mode);
    for (const app of ["game", "code"])
        assert.equal(context(false, "focus", app, true, "late"), app);
    assert.equal(context(false, "focus", "", true, "late"), "music");
    assert.equal(context(false, "focus", "", false, "late"), "late");
});

test("clicks and rotation stay in the active context", () => {
    for (const key of ["focus", "shortBreak", "longBreak", "game", "code", "music"])
        assert.ok(groups[key][1].includes(pick(key, [], () => 0).text));
});

test("a game on another workspace outranks a focused editor until closed", () => {
    const windows = [windowContext("com.microsoft.VSCode", []), windowContext("steam_app_427520", [])];
    assert.equal(appContext(windows, true, false), "game");
    assert.equal(appContext(windows, false, false), "game");
    windows.pop();
    assert.equal(appContext(windows, true, false), "code");
});

test("music resumes when the editor grace period expires or the last editor closes", () => {
    const current = (windows, focused, grace) =>
        context(false, "focus", appContext(windows, focused, grace), true, "night");
    assert.equal(current(["code"], false, false), "music");
    assert.equal(current(["code"], true, false), "code");
    assert.equal(current(["code"], false, true), "code");
    assert.equal(current(["code"], false, false), "music");
    assert.equal(current([], false, true), "music");
});

test("late nights override music for code, breaks retain priority", () => {
    assert.equal(combined("code", true, "late"), "codeLate");
    assert.equal(combined("game", false, "late"), "gameLate");
    assert.equal(combined("code", true, "day"), "codeMusic");
    assert.equal(combined("focus", true, "late"), "flow");
    for (const phase of ["shortBreak", "longBreak"])
        assert.equal(combined(phase, true, "late"), phase);
});

test("two normal clicks, four protests, then silence", () => {
    assert.deepEqual([1, 2, 3, 4, 5, 6, 7, 8].map(n => poke(n)?.text),
        [undefined, undefined, "Hey!", "Stop poking!", "Bruh…", "Hands off!", "…", "…"]);
});

test("recognizes named headset outputs without treating speakers as headphones", () => {
    for (const name of ["USB Headset", "Headphones", "AirPods Pro", "Наушники"])
        assert.ok(headphones(name));
    assert.equal(headphones("Built-in Speakers"), false);
});

test("event reactions only count visible time, expire while hidden and respect silence", () => {
    const qml = fs.readFileSync(__dirname + "/../services/AvatarThoughts.qml", "utf8");
    const methods = ["click", "react"].map(name =>
        qml.match(new RegExp("    function " + name + ".*?\\n    }", "s"))[0].replace(/: (string|void)/g, "")).join("\n");
    const timer = () => ({running: false, restart() { this.running = true; },
        start() { this.restart(); }, stop() { this.running = false; }});
    const state = {Thoughts: {pick, poke}, recent: [], clicks: 0, viewers: 0,
        rotation: timer(), rotateAt: 0, context: "day", normalContext: "day", startup: timer(), expiry: timer(), silence: timer(), clickReset: timer(),
        protestEnd: timer(), next() {}, reaction: null, protest: null, visibleMs: 0};
    state.root = state;
    const run = script => vm.runInNewContext(script, state);
    run(methods);
    const viewersChanged = qml.match(/onViewersChanged: \{(.*?)\n    }/s)[1];
    const tick = qml.match(/interval: 250\s+repeat: true\s+running: ([^\n]+)\s+onTriggered: (\{.*?\n        })/s);
    state.interval = 250;
    const advance = n => run("for(let i=0;i<" + n + ";i++) if (" + tick[1] + ") " + tick[2]);
    state.react("pad");
    assert.ok(state.expiry.running);
    advance(10);
    assert.equal(state.visibleMs, 10000);
    state.viewers = 1;
    run(viewersChanged);
    assert.ok(!state.expiry.running);
    advance(20);
    assert.equal(state.visibleMs, 5000);
    state.viewers = 0;
    run(viewersChanged);
    assert.ok(state.expiry.running);
    advance(10);
    state.viewers = 1;
    run(viewersChanged);
    advance(20);
    assert.equal(state.reaction, null);
    for (let i = 0; i < 8; ++i) state.click();
    assert.equal(state.clicks, 7);
    assert.ok(state.silence.running);
    assert.equal(state.protest.text, "…");
});

test("hidden dashboard stops rotation, reopening preserves the deadline or refreshes once", () => {
    const qml = fs.readFileSync(__dirname + "/../services/AvatarThoughts.qml", "utf8");
    const changed = qml.match(/onViewersChanged: \{(.*?)\n    }/s)[1];
    const state = {
        viewers: 0, reaction: null, context: "day", normalContext: "day",
        rotateAt: 3000, Date: {now: () => 1000}, expiry: {stop() {}},
        rotation: {stop() { state.delay = null; }},
        scheduleRotation(ms) { state.delay = ms; },
        next() { state.calls++; }, calls: 0
    };
    const show = n => { state.viewers = n; vm.runInNewContext(changed, state); };
    show(1);
    assert.equal(state.delay, 2000);
    show(2);
    show(1);
    assert.equal(state.calls, 0);
    show(0);
    assert.equal(state.delay, null);
    state.context = "code";
    show(1);
    assert.equal(state.calls, 1);
    show(0);
    state.context = "day";
    state.rotateAt = 900;
    show(1);
    assert.equal(state.calls, 2);
});
