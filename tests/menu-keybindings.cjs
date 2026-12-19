const test = require("node:test");
const assert = require("node:assert/strict");
const fs = require("node:fs");
const path = require("node:path");
const vm = require("node:vm");
const { execFileSync } = require("node:child_process");

const root = path.resolve(__dirname, "..");
const model = {};
vm.runInNewContext(fs.readFileSync(path.join(root, "modules/launcher/services/MenuModel.js"), "utf8"), model);

test("category menu filters empty groups and searches within one category", () => {
    const bindings = [
        ["SUPER + J    → Toggle split direction", "lua", 'hl.dsp.layout("togglesplit")'],
        ["SUPER + 1    → Go to workspace 1", "info", "Workspaces"],
        ["SUPER + C    → Open VS Code", "exec", "code"]
    ].map(([display, dispatcher, arg]) => ({ display, dispatcher, arg, category: model.bindingGroup(dispatcher, arg) }));
    const groups = model.bindingRows(bindings, "", "");
    assert.deepEqual(Array.from(groups, g => g.bindingCategory), ["Applications", "Windows", "Workspaces"]);
    assert.ok(groups.every(g => g.type === "submenu"));
    assert.equal(model.bindingRows(bindings, "", "Win")[0].label, "Windows");
    assert.equal(model.bindingRows(bindings, "Windows", "code").length, 0);
    const [row] = model.bindingRows(bindings, "Windows", "SPLIT");
    assert.equal(row.label, "SUPER + J");
    assert.equal(row.desc, "Toggle split direction");
    assert.equal(row.arg, bindings[0].arg);
});

test("Lua callbacks follow remapped keys without invoking the callback", t => {
    const home = fs.mkdtempSync(path.join(require("node:os").tmpdir(), "menu-binds-"));
    t.after(() => fs.rmSync(home, { recursive: true, force: true }));
    fs.mkdirSync(path.join(home, ".config/hypr"), { recursive: true });
    fs.writeFileSync(path.join(home, ".config/hypr/hyprland.lua"), `
        package.loaded.variables = { kbGoToWsGroup = "ALT", kbWindowPip = { "SUPER + B", "CTRL + P" } }
        local function callback() error("must never run") end
        hl.bind("ALT + 0", callback)
        hl.bind("CTRL + P", callback)
        hl.bind("SUPER + A", callback, { description = "My action" })
    `);
    const dump = [[8, "0"], [4, "P"], [64, "A"]].map(([mask, key]) =>
        `bind\n\tmodmask: ${mask}\n\tkey: ${key}\n\tdispatcher: function: 0x123\n\targ: 42`).join("\n");
    fs.writeFileSync(path.join(home, "hyprctl"), `#!/bin/sh
case "$1" in
devices) echo 'active keymap: test';;
binds) cat <<'END'
${dump}
END
;;
*) exit 1;;
esac
`, { mode: 0o700 });
    const output = execFileSync(path.join(root, "assets/menu/bin/menu-keybindings"), ["--records"], {
        encoding: "utf8", env: { HOME: home, XDG_CACHE_HOME: home, PATH: home + ":" + process.env.PATH }
    });
    assert.match(output, /Go to group 10\tinfo\tWorkspace groups/);
    assert.match(output, /Picture in picture\tinfo\tWindows/);
    assert.match(output, /My action\tinfo\tOther/);
    assert.doesNotMatch(output, /0x123/);
});
