// Pure helpers for parsing JSONC menu definitions and merging user overrides
// over the bundled default tree. Kept dependency-free so the logic can be
// tested outside Quickshell as well.

function parseJsonc(text) {
    let out = "";
    let inString = false;
    let escaped = false;

    for (let i = 0; i < text.length; i++) {
        const ch = text[i];
        const next = i + 1 < text.length ? text[i + 1] : "";

        if (inString) {
            out += ch;
            if (escaped) {
                escaped = false;
            } else if (ch === "\\") {
                escaped = true;
            } else if (ch === "\"") {
                inString = false;
            }
            continue;
        }

        if (ch === "\"") {
            inString = true;
            out += ch;
        } else if (ch === "/" && next === "/") {
            i += 2;
            while (i < text.length && text[i] !== "\n")
                i++;
            if (i < text.length)
                out += "\n";
        } else if (ch === "/" && next === "*") {
            out += " ";
            i += 2;
            while (i + 1 < text.length && !(text[i] === "*" && text[i + 1] === "/")) {
                if (text[i] === "\n")
                    out += "\n";
                i++;
            }
            if (i + 1 >= text.length)
                throw new SyntaxError("Unterminated block comment");
            i++;
        } else if (ch === "}" || ch === "]") {
            out = out.replace(/,(\s*)$/, "$1") + ch;
        } else {
            out += ch;
        }
    }

    const tree = JSON.parse(out);
    if (!tree || typeof tree !== "object" || Array.isArray(tree))
        throw new SyntaxError("Expected a menu object");
    return tree;
}

// Merge user entries on top of the bundled defaults. Existing keys are
// shallow-merged so a user can tweak a single field (for example setting
// `enabled: false` or overriding `action`) without copying the full entry.
// New keys from the user file are appended in declaration order.
function mergeTrees(baseTree, userTree) {
    const merged = {};
    if (baseTree && typeof baseTree === "object") {
        for (const key of Object.keys(baseTree)) {
            const entry = baseTree[key];
            if (entry && typeof entry === "object")
                merged[key] = Object.assign({}, entry);
        }
    }

    if (userTree && typeof userTree === "object") {
        for (const key of Object.keys(userTree)) {
            const entry = userTree[key];
            if (!entry || typeof entry !== "object")
                continue;
            if (merged[key])
                merged[key] = Object.assign({}, merged[key], entry);
            else
                merged[key] = Object.assign({}, entry);
        }
    }

    return merged;
}

function shellQuote(value) {
    return `'${String(value ?? "").replace(/'/g, "'\\''")}'`;
}

function appRows(entries) {
    return entries.slice().sort((a, b) => String(a.name).localeCompare(String(b.name))).map(entry => ({
        type: "app",
        entry,
        icon: entry.icon,
        label: entry.name ?? "",
        desc: entry.comment ?? entry.genericName ?? ""
    }));
}

function conditions(nodes) {
    const set = new Set();
    for (const node of nodes) {
        for (const expr of [node.when, node.checked, node.disabled]) {
            if (expr)
                set.add(expr);
        }
    }
    return [...set];
}

function searchScore(node, needle) {
    const label = (node.label ?? "").toLowerCase();
    const leaf = String(node.id).split(".").pop().replace(/[._-]+/g, " ");
    const name = [label, leaf, ...(node.aliases ?? [])].join(" ").toLowerCase();
    const description = (node.desc ?? "").toLowerCase().split(/\s+/);
    if (!needle.split(/\s+/).every(t => name.includes(t) || description.includes(t)))
        return null;
    if (label === needle)
        return String(node.id).includes(".") ? 0 : 2;
    if (label.startsWith(needle))
        return 10;
    if (label.includes(needle))
        return 30;
    return name.includes(needle) ? 40 : 60;
}

if (typeof module !== "undefined") {
    module.exports = {
        parseJsonc: parseJsonc,
        mergeTrees: mergeTrees,
        shellQuote: shellQuote
    };
}

const bindingGroups = [
    ["Shell", "desktop_windows"],
    ["Applications", "apps"],
    ["Windows", "select_window"],
    ["Workspaces", "grid_view"],
    ["Workspace groups", "view_carousel"],
    ["Special workspaces", "layers"],
    ["Utilities", "handyman"],
    ["Media & volume", "volume_up"],
    ["Other", "keyboard"]
];

function bindingGroup(dispatcher, arg) {
    if (dispatcher === "info")
        return arg;
    if (dispatcher === "exec") {
        if (/^(wpctl|pactl) /.test(arg))
            return "Media & volume";
        if (/^(caelestia shell |qs -c caelestia kill|systemctl |notify-send )/.test(arg))
            return "Shell";
        if (/^(caelestia (record|screenshot)|hyprpicker |qs -c caelestia ipc call picker )|fuzzel|cliphist/.test(arg))
            return "Utilities";
        return "Applications";
    }
    if (arg.includes("caelestia:media"))
        return "Media & volume";
    if (/caelestia:(clipboard|screenshot)/.test(arg))
        return "Utilities";
    if (arg.startsWith("hl.dsp.global("))
        return "Shell";
    if (/workspace\s*=\s*"(special:|e\+0)/.test(arg))
        return "Special workspaces";
    if (/workspace\s*=\s*"[+-]10"/.test(arg))
        return "Workspace groups";
    if (/workspace\s*=/.test(arg))
        return "Workspaces";
    if (/^hl\.dsp\.(window|focus|group|layout)\b/.test(arg))
        return "Windows";
    return "Other";
}

function bindingRows(bindings, category, query) {
    const needle = query.trim().toLowerCase();
    if (!category) {
        const present = new Set(bindings.map(b => b.category));
        return bindingGroups.filter(([label]) => present.has(label) && label.toLowerCase().includes(needle))
            .map(([label, icon]) => ({ type: "submenu", bindingCategory: label, label, icon }));
    }
    return bindings.filter(b => b.category === category && b.display.toLowerCase().includes(needle))
        .map(b => {
            const [chord, ...action] = b.display.split(" → ");
            return {
                type: "binding",
                label: chord.trim(),
                desc: action.join(" → "),
                icon: b.dispatcher === "info" ? "info" : "keyboard",
                dispatcher: b.dispatcher,
                arg: b.arg
            };
        });
}
