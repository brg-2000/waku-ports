pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton {
    id: root
    property var tracks: []
    property real updatedAt: 0
    property bool fresh: false
    readonly property string directory: Quickshell.env("LOCALAPPDATA")
    readonly property bool needed: !!Players.active && Players.active.identity === "Zen" && !Players.active.trackAlbum

    function clear() {
        tracks = [];
        updatedAt = 0;
        fresh = false;
    }
    function checkAge() {
        const age = Date.now() - updatedAt;
        fresh = needed && updatedAt > 0 && age >= -5000 && age <= 90000;
    }
    function accept(raw) {
        try {
            if (raw.length > 32768) { clear(); return; }
            const data = JSON.parse(raw);
            if (data.schemaVersion !== 1 || data.source !== "deezer" || !Array.isArray(data.tracks) || data.tracks.length > 20 || typeof data.updatedAt !== "string") { clear(); return; }
            const stamp = Date.parse(data.updatedAt.replace(/(\.\d{3})\d+Z$/, "$1Z"));
            if (!Number.isFinite(stamp)) { clear(); return; }
            const clean = [];
            for (const t of data.tracks) {
                if (!t || typeof t.title !== "string" || typeof t.artist !== "string" || typeof t.album !== "string" || t.title.length > 512 || t.artist.length > 512 || t.album.length > 512) { clear(); return; }
                clean.push(t);
            }
            tracks = clean;
            updatedAt = stamp;
            checkAge();
        } catch (e) { clear(); }
    }
    function normalized(s) { return String(s || "").trim().toLowerCase(); }
    function albumFor(player) {
        if (!player) return "";
        if (player.trackAlbum) return player.trackAlbum;
        if (player.identity !== "Zen" || !fresh) return "";
        const title = normalized(player.trackTitle);
        const artist = normalized(player.trackArtist);
        if (!title || !artist) return "";
        let album = "";
        for (const t of tracks) {
            if (normalized(t.title) !== title || normalized(t.artist) !== artist) continue;
            const candidate = t.album.trim();
            if (!candidate || (album && normalized(album) !== normalized(candidate))) return "";
            album = candidate;
        }
        return album;
    }
    onNeededChanged: {
        clear();
        if (needed && directory) reader.reload();
    }
    FileView {
        id: reader
        path: root.directory ? root.directory + "/CelesteMediaBridge/metadata.json" : ""
        printErrors: false
        watchChanges: root.needed
        onFileChanged: if (root.needed) reload()
        onLoaded: if (root.needed) root.accept(text())
        onLoadFailed: root.clear()
    }
    Timer {
        interval: 2000
        repeat: true
        running: root.needed && !!root.directory
        onTriggered: {
            root.checkAge();
            reader.reload();
        }
    }
}
