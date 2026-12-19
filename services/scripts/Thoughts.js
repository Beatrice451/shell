const groups = {
    flow: ["graphic_eq", ["Flow state.", "Beat by beat.", "Focus mix.", "Bass at work."]],
    codeMusic: ["code", ["In the zone.", "Lo-fi bugs.", "Code remix.", "Beat drops."]],
    codeLate: ["code", ["Night build.", "Sleep.py", "3 AM commits.", "git sleep."]],
    gameLate: ["sports_esports", ["Last game?", "Sure. Last.", "Sleep DLC?", "Dawn raid."]],
    pad: ["sports_esports", ["Let's play!", "Co-op?", "Pad online.", "Aim assist?"]],
    low: ["battery_alert", ["Charge it!", "Feed the pad!", "Low juice.", "Cable pls."]],
    done: ["task_alt", ["Good job!", "You did it.", "GG, brain.", "Task slain."]],
    wake: ["waving_hand", ["I'm back…", "Nice nap.", "Miss me?", "Five more…"]],
    quiet: ["do_not_disturb_on", ["Shhh…", "Ghost mode.", "Finally quiet.", "Go away."]],
    headset: ["headphones", ["Music time?", "Ears ready.", "Plugged in.", "DJ mode?"]],
    record: ["videocam", ["Say cheese!", "We're live?", "Act natural.", "Hi, Mom!"]],
    hot: ["memory", ["I'm melting…", "Fan go brr.", "CPU BBQ.", "Send ice."]],
    dayUp: ["bedtime", ["I need sleep.", "24h club.", "Still up?", "Nap. Please."]],
    focus: ["center_focus_strong", ["Locked in.", "Deep focus…", "No tabs.", "Brain online.", "Do the thing.", "Shh. Thinking."]],
    shortBreak: ["coffee", ["Quick nap?", "Stretch!", "Coffee run.", "Blink twice.", "Unclench.", "Water. Now."]],
    longBreak: ["weekend", ["Freedom!", "Touch grass.", "BRB. Maybe.", "Nap unlocked.", "Snack quest.", "Carry me."]],
    game: ["sports_esports", ["One more…", "GG ez.", "Blame lag.", "Nice aim…", "Respawn?", "All planned."]],
    code: ["code", ["It compiles?", "One last fix…", "Ship it.", "Bug farming.", "Works here.", "git blame…"]],
    music: ["headphones", ["Vibing…", "On repeat.", "Turn it up!", "Good taste.", "Bass pls.", "No skips."]],
    morning: ["coffee", ["Too early…", "Coffee. Now.", "5 more min…", "That alarm?!", "Booting…", "Morning-ish."]],
    day: ["light_mode", ["Lunch yet?", "Busy-ish.", "Nap o'clock.", "Peak effort.", "Working hard…", "Work? Nah."]],
    evening: ["wb_twilight", ["Finally…", "Clocking out.", "Couch time.", "Dinner when?", "Plans? Nope.", "Cozy mode."]],
    night: ["bedtime", ["Still awake?", "Last tab…", "Sleep soon™", "Yawning…", "Pillow time.", "Last video?"]],
    late: ["dark_mode", ["Go to bed.", "Seriously?", "Sleep is free.", "RIP tomorrow.", "We live here?", "Birds soon…"]],
    idle: ["chat_bubble", ["Head empty.", "Arch btw…", "Meow?", "Skill issue.", "Brain AFK.", "Hyprland…", "404 thoughts", "Send snacks.", "Hmm…", "It was DNS."]]
};

function period(hour) {
    if (hour < 2 || hour >= 22) return "night";
    if (hour < 6) return "late";
    if (hour < 10) return "morning";
    if (hour < 17) return "day";
    return "evening";
}

function windowContext(appClass, categories) {
    const id = appClass.toLowerCase();
    if (/^(steam|steamwebhelper|lutris|heroic|com\.valvesoftware\.steam|org\.prismlauncher\.prismlauncher)$/.test(id))
        return "";
    if (/^(steam_app_\d+|factorio|aces|atomicheart(-win64-shipping)?(\.exe)?|horizonforbiddenwest(\.exe)?)$/.test(id) || categories.includes("Game"))
        return "game";
    if (/^(code(-oss|-insiders)?|com\.microsoft\.vscode|codium|vscodium|cursor|zed|dev\.zed\.zed|sublime_text|neovide|jetbrains-(idea|pycharm|clion|webstorm|goland|rider|rustrover|phpstorm).*)$/.test(id) || categories.includes("IDE"))
        return "code";
    return "";
}

function appContext(windows, editorFocused, graceRunning) {
    if (windows.includes("game"))
        return "game";
    if (editorFocused || (graceRunning && windows.includes("code")))
        return "code";
    return "";
}

function isMusic(player) {
    if (!player?.isPlaying)
        return false;
    const url = player.metadata?.["xesam:url"] ?? "";
    return /spotify|strawberry|audacious|rhythmbox|clementine|elisa|yandex music|яндекс музыка|tidal|music player/i.test(player.identity)
        || /^(spotify:|https?:\/\/(music\.youtube\.com|open\.spotify\.com|music\.yandex\.(ru|com)|soundcloud\.com)\/)/i.test(url)
        || /\.(mp3|flac|ogg|opus|m4a|wav|aac)([?#]|$)/i.test(url);
}

function context(running, mode, app, music, time) {
    if (running)
        return mode;
    return app || (music ? "music" : time);
}

function combined(base, music, time) {
    if (base === "focus" && music) return "flow";
    if (base === "game" && time === "late") return "gameLate";
    if (base === "code" && time === "late") return "codeLate";
    if (base === "code" && music) return "codeMusic";
    return base;
}

function poke(count) {
    const lines = ["Hey!", "Stop poking!", "Bruh…", "Hands off!", "…"];
    return count < 3 ? null : { icon: "mood_bad", text: lines[Math.min(count - 3, 4)] };
}

function headphones(name) {
    return /headphones?|headset|earbuds?|airpods|наушники|гарнитура/i.test(name);
}

function pick(current, recent, random = Math.random) {
    const [icon, phrases] = groups[["morning", "day", "evening", "night", "late"].includes(current) && random() < 0.3 ? "idle" : current];
    const available = phrases.filter(text => !recent.includes(text));
    return { icon, text: available[Math.floor(random() * available.length)] };
}
