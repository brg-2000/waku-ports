.pragma library

function winFocused(g, addr) {
    return g.windows.some(t => t.address === addr);
}

function onActiveWs(g) {
    return g.windows.some(t => t.wsActive !== false && !t.minimized);
}

function allMinimized(g) {
    return g.windows.length > 0 && g.windows.every(t => t.minimized);
}

function busy(g) {
    return g.windows.some(t => t.progressState === "indeterminate");
}

function windowCount(g) {
    return g.windows.length;
}

function shown(all, overflow, capacity, addr) {
    if (!overflow)
        return all;
    const keep = Math.max(1, capacity - 1);
    const out = all.slice(0, keep);
    const f = all.find(g => winFocused(g, addr));
    if (f && !out.includes(f))
        out[keep - 1] = f;
    return out;
}

function focusedIndex(shown, addr) {
    return shown.findIndex(g => winFocused(g, addr));
}

function groupAt(list, i) {
    return list[i] ?? null;
}

function avail(bar, fullCell) {
    const others = bar.children.filter(c => c.entryId && c.entryId !== "activeWindow" && c.entryId !== "spacer");
    const otherHeight = others.reduce((acc, curr) => acc + (curr.item?.nonAnimHeight ?? curr.height), 0);
    return Math.max(0, bar.height - otherHeight - bar.spacing * (bar.children.length - 1) - bar.vPadding * 2 - fullCell * 2);
}

function closePopout(bar) {
    bar.popouts.hasCurrent = false;
}

function appForKey(children, key) {
    for (let i = 0; i < children.length; i++) {
        const c = children[i];
        if (c.isApp && c.modelData?.key === key)
            return c;
    }
    return null;
}

function appAt(column, x, y) {
    const c = column.childAt(x, y);
    return c?.isApp ? c : null;
}
function length(values) { return values.length; }


function favourites(apps, patterns) {
    const result = [];
    for (let i = 0; i < patterns.length; i++) {
        let regex;
        try { regex = new RegExp(patterns[i]); } catch (e) { continue; }
        for (let j = 0; j < apps.length; j++) {
            const entry = apps[j].entry;
            if (entry && regex.test(entry.id) && !result.some(e => e.id === entry.id))
                result.push(entry);
        }
    }
    return result;
}

function identity(value) {
    return String(value || "").toLowerCase().replace(/\\/g, "/").split("/").pop().replace(/\.exe$/, "").replace(/[^a-z0-9]/g, "");
}

function aliases(entry) {
    const known = {
        "File Explorer": ["explorer"],
        "Zen": ["zen", "zenbrowser", "f0dc299d809b9700"],
        "Anytype": ["anytype", "comanytypeanytype"],
        "Steam/Steam": ["steam", "valvesteamclient"],
        "REAPER (x64)/REAPER (x64)": ["reaper", "reaperx64"]
    };
    return known[entry.id] || [identity(entry.id), identity(entry.name)].filter(Boolean);
}

function emptyItem() {
    return {group: null, entry: null, key: "", exe: "", windows: [], icon: "", progressState: "none", progress: 0};
}

function row(group, entry, shell) {
    if (group) return {group: group, entry: entry, key: group.key, exe: group.exe,
        windows: group.windows, icon: group.icon, progressState: group.progressState, progress: group.progress};
    return {group: null, entry: entry, key: "pin:" + entry.id, exe: entry.name,
        windows: [], icon: shell.iconPath(entry.icon, "image-missing"), progressState: "none", progress: 0};
}

function merge(groups, pins, shell, apps) {
    const recognized = groups.map(g => entryForGroup(g, apps));
    const used = [];
    const result = [];
    for (let i = 0; i < pins.length; i++) {
        const entry = pins[i];
        const group = groups.find((g, j) => !used.includes(g) && recognized[j]?.id === entry.id);
        if (group) used.push(group);
        result.push(row(group || null, entry, shell));
    }
    for (let j = 0; j < groups.length; j++)
        if (!used.includes(groups[j])) result.push(row(groups[j], null, shell));
    return result;
}

function entryForGroup(group, apps) {
    if (!group) return null;
    const entries = [];
    for (const app of apps) {
        const e = app.entry;
        if (e && !entries.some(x => x.id === e.id)) entries.push(e);
    }
    const lower = v => String(v || "").toLowerCase();
    const keys = [identity(group.exe), identity(group.key)].filter(Boolean);
    const raw = [...new Set(group.windows.map(w => lower(w.nativeAppId)).filter(Boolean))];
    const knownIds = ["File Explorer", "Zen", "Anytype", "Steam/Steam", "REAPER (x64)/REAPER (x64)"];
    function matchRaw(id) {
        if (id.startsWith("aumid:")) {
            const matches = entries.filter(e => lower(e.id) === id.slice(6));
            if (matches.length) return matches;
        }
        if (id.startsWith("explorer:")) return entries.filter(e => e.id === "File Explorer");
        if (id.startsWith("path:")) {
            const path = id.slice(5).split("|")[0].replace(/\//g, "\\");
            const matches = entries.filter(e => {
                const cmd = lower(e.execString).trim();
                return (cmd === path || cmd === '"' + path + '"');
            });
            if (matches.length) return matches;
        }
        return [];
    }
    const exact = raw.map(matchRaw);
    if (exact.some(x => x.length > 0)) {
        if (exact.every(x => x.length === 1 && x[0].id === exact[0][0]?.id)) return exact[0][0];
        return null;
    }
    const known = entries.filter(e => knownIds.includes(e.id) && aliases(e).some(a => keys.includes(a)));
    if (known.length) return known.length === 1 ? known[0] : null;
    // Packaged applications: only use the shortened identity when unique.
    const packaged = entries.filter(e => {
        const id = lower(e.id);
        return id.includes("!") && keys.includes(identity(id.split("!")[0].split("_")[0]));
    });
    if (packaged.length) return packaged.length === 1 ? packaged[0] : null;
    // A native identifier that could not be resolved is not evidence for a different shortcut.
    if (raw.some(id => id.startsWith("aumid:") || id.startsWith("path:") || id.startsWith("explorer:"))) return null;
    const found = entries.filter(e => aliases(e).some(a => keys.includes(a)));
    return found.length === 1 ? found[0] : null;
}


function moveEntry(items, source, target, getId) {
    const result = items.slice();
    const from = result.findIndex(x => getId(x) === source);
    const to = result.findIndex(x => getId(x) === target);
    if (from < 0 || to < 0 || from === to) return result;
    const item = result.splice(from, 1)[0];
    result.splice(to, 0, item);
    return result;
}
function previewOrder(items, source, target) {
    if (!source || !target) return items;
    return moveEntry(items, source, target, x => x.entry ? x.entry.id : "");
}
function exactFavourite(id) {
    return "^" + String(id).replace(/[.*+?^${}()|[\]\\]/g, "\\$&") + "$";
}
function reorderedPatterns(apps, patterns, source, target) {
    const pins = favourites(apps, patterns);
    if (!pins.some(x => x.id === source) || !pins.some(x => x.id === target)) return null;
    const ordered = moveEntry(pins, source, target, x => x.id).map(x => exactFavourite(x.id));
    // Keep unmatched and broad rules for applications not currently present.
    const exacts = pins.map(x => exactFavourite(x.id));
    for (let i = 0; i < patterns.length; i++) {
        if (!exacts.includes(patterns[i])) ordered.push(patterns[i]);
    }
    return ordered;
}
