.pragma library
function length(values) { return values.length; }
function norm(s) { return String(s || '').trim().toLowerCase().replace(/\s+/g, ' '); }
function baseTitle(s) { return String(s || '').replace(/\s*\((?:\d{4}\s+)?remaster(?:ed)?(?:\s+\d{4})?\)\s*$/i, '').trim(); }
function parseLrc(s) {
    const rows = [];
    const offsetMatch = String(s).match(/\[offset:([+-]?\d+)\]/i);
    const offset = offsetMatch ? Number(offsetMatch[1]) : 0;
    String(s).split(/\r?\n/).forEach(line => {
        const re = /\[(\d+):(\d{2})(?:[.:](\d{1,3}))?\]/g;
        let m; const times = [];
        while ((m = re.exec(line)) !== null) {
            times.push(Number(m[1])*60 + Number(m[2]) + Number('0.'+(m[3] || '0')));
        }
        const text = line.replace(re, '').trim();
        times.forEach(t => rows.push({time: Math.max(0,t-offset/1000), text: text}));
    });
    rows.sort((a,b) => a.time-b.time);
    return rows;
}
function choose(results, artist, title, album, duration) {
    let best = null, score = -Infinity;
    for (const r of results) {
        if (!r || r.instrumental || norm(r.artistName)!==norm(artist) || norm(r.trackName)!==norm(title)) continue;
        const d = Number(r.duration);
        if (!(duration>0 && d>0) || Math.abs(d-duration)>5) continue;
        const rows = parseLrc(r.syncedLyrics || '');
        if (!rows.some(x => x.text)) continue;
        const s = -Math.abs(d-duration) + (album && norm(album)===norm(r.albumName) ? 2 : 0);
        if (s>score) { score=s; best={rows:rows, candidate:{title:r.trackName,artist:r.artistName,album:r.albumName || ''}}; }
    }
    return best;
}
function indexAt(rows,t) {
    let lo=0, hi=rows.length;
    while(lo<hi) { const mid=Math.floor((lo+hi)/2); if(rows[mid].time<=t) lo=mid+1; else hi=mid; }
    return lo-1;
}

function channelKey(s) {
    return norm(s).replace(/[\s._\-–—]/gu, '');
}
function videoTitle(s) {
    return String(s || '').replace(/\s*(?:\((?:official (?:music video|video|audio|lyric video)|lyrics? video)\)|\[(?:official (?:music video|video|audio|lyric video)|lyrics? video)\])\s*$/i, '').trim();
}
function searchVariants(artist, title) {
    const out = [];
    function add(a,t) {
        if (a && t && !out.some(v => norm(v.artist)===norm(a) && norm(v.title)===norm(t)))
            out.push({artist:a,title:t});
    }
    add(artist,title);
    add(artist,baseTitle(title));
    let a=artist, t=videoTitle(title);
    const m=t.match(/^(.+?)\s+[-–—]\s+(.+)$/);
    if (m) {
        const prefix=channelKey(m[1]);
        const channel=channelKey(artist);
        if (prefix && (channel===prefix || channel===prefix+'vevo' || channel===prefix+'official' || channel===prefix+'topic')) {
            a=m[1].trim(); t=m[2].trim();
        }
    }
    add(a,t);
    add(a,baseTitle(t));
    return out;
}

function choosePlain(groups, album, duration) {
    let best=null, score=-Infinity;
    for (const group of groups) {
        for (const r of group.results) {
            if (!r || r.instrumental || norm(r.artistName)!==norm(group.artist) || norm(r.trackName)!==norm(group.title)) continue;
            const d=Number(r.duration);
            if (!(duration>0 && d>0) || Math.abs(d-duration)>5 || typeof r.plainLyrics!=="string" || !r.plainLyrics.trim()) continue;
            const s=-Math.abs(d-duration)+(album && norm(album)===norm(r.albumName)?2:0);
            if(s>score) { score=s; best={lines:r.plainLyrics.trim().split(/\r\n|\n|\r/),candidate:{title:r.trackName,artist:r.artistName,album:r.albumName || ""}}; }
        }
    }
    return best;
}
