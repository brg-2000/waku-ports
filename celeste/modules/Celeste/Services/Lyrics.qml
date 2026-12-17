pragma Singleton
import QtQuick
import Celeste.Config
import "LyricsHelpers.js" as H

QtObject {
    id: root
    final property var lyrics: []
    property string mode: "none"
    property var plainGroups: []
    final property int backend: 0
    final property int preferredBackend: GlobalConfig.services.lyricsBackend
    final property var lyricCandidates: []
    final property var selectedCandidate: ({title:"",artist:"",album:""})
    final property bool loading: false
    readonly final property bool hasLyrics: H.length(lyrics)>0
    final property real offset: 0
    final property string trackArtist: ""
    final property string trackTitle: ""
    property string album: ""
    property real duration: 0
    property string key: ""
    property int generation: 0
    property var rows: []
    property var request: null
    property var searchResults: []
    property string searchTitle: ""
    property string searchArtist: ""
    property var variants: []
    property var debounce: Timer { interval: 1000; repeat: false; onTriggered: root.lookup(0, root.generation) }
    property var deadline: Timer { interval: 10000; repeat: false; onTriggered: root.fail("timeout") }
    onPreferredBackendChanged: refresh()
    function indexForTime(time: real): int { return H.indexAt(rows,time+offset/1000); }
    function timeForIndex(index: int): real { return index>=0 && index<rows.length ? Math.max(0,rows[index].time-offset/1000) : 0; }
    function cancel() {
        generation++;
        debounce.stop(); deadline.stop();
        const old=request; request=null;
        if(old) old.abort();
    }
    function reset() {
        mode="none"; plainGroups=[];
        searchResults=[]; searchTitle=""; searchArtist=""; variants=[];
        rows=[]; lyrics=[]; lyricCandidates=[];
        selectedCandidate=({title:"",artist:"",album:""}); backend=0; loading=false; offset=0;
    }
    function clearTrack(): void { cancel(); key=""; trackArtist=""; trackTitle=""; album=""; duration=0; reset(); }
    function setTrack(artist: string,title: string,album: string,duration: real): void {
        const validDuration = Number.isFinite(duration)
            && duration > 0
            && duration < 2147483647;

        const sameTrack = artist === trackArtist
            && title === trackTitle
            && !!artist && !!title;

        if (sameTrack && key && root.duration > 0
                && (!validDuration || Math.abs(duration-root.duration)<=1)) {

            if (album && H.norm(album)!==H.norm(root.album)) {
                root.album=album;
                reconsiderAlbum();
            }
            return;
        }

        const effectiveDuration = validDuration ? duration : 0;
        const k = JSON.stringify([artist,title,Math.round(effectiveDuration)]);

        if (k===key) {
            if (album && H.norm(album)!==H.norm(root.album)) {
                root.album=album;
                reconsiderAlbum();
            }
            return;
        }

        cancel();
        reset();

        key=k;
        trackArtist=artist;
        trackTitle=title;
        root.album=album;
        root.duration=effectiveDuration;

        if (!artist || !title)
            return;

        if (preferredBackend!==0 && preferredBackend!==2)
            return;

        if (!validDuration) {
            console.info("CELESTE_LYRICS | waiting for duration");
            return;
        }

        variants=H.searchVariants(artist,title);
        loading=true;
        debounce.restart();
    }

    function reconsiderAlbum() {
        if (mode === "plain") { showPlain(); return; }
        if (!searchResults.length || !searchTitle) return;

        const best=H.choose(
            searchResults,searchArtist,searchTitle,album,duration
        );

        if (!best) return;

        const sameRows=JSON.stringify(rows)===JSON.stringify(best.rows);
        const sameCandidate=JSON.stringify(selectedCandidate)===JSON.stringify(best.candidate);

        if (sameRows && sameCandidate) return;

        selectedCandidate=best.candidate;
        lyricCandidates=[best.candidate];
        backend=2;

        if (!sameRows) {
            rows=best.rows;
            lyrics=rows.map(r=>r.text);
        }

        console.info("CELESTE_LYRICS | album refinement | local");
    }

    function refresh(): void {
        const a=trackArtist,t=trackTitle,b=album,d=duration;
        key=""; setTrack(a,t,b,d);
    }
    function showPlain() {
        const best=H.choosePlain(plainGroups,album,duration);
        if (!best) return false;
        rows=[]; mode="plain"; backend=2;
        selectedCandidate=best.candidate; lyricCandidates=[best.candidate];
        lyrics=best.lines;
        return true;
    }
    function fail(reason) { cancel(); showPlain(); loading=false; console.warn("CELESTE_LYRICS | "+reason); }
    function lookup(index, token) {
        if(token!==generation) return;
        if(index>=variants.length) { loading=false; console.info(showPlain() ? "CELESTE_LYRICS | plain match" : "CELESTE_LYRICS | no lyrics match"); return; }
        const artist=variants[index].artist, title=variants[index].title;
        const xhr=new XMLHttpRequest(); request=xhr;
        xhr.onreadystatechange=function() {
            if(xhr.readyState!==XMLHttpRequest.DONE || token!==generation || request!==xhr) return;
            deadline.stop(); request=null;
            if(xhr.status!==200) { fail("HTTP "+xhr.status); return; }
            let result;
            try { result=JSON.parse(xhr.responseText); } catch(e) { fail("invalid JSON"); return; }
            if(!Array.isArray(result)) { fail("invalid response"); return; }
            plainGroups=plainGroups.concat([{artist:artist,title:title,results:result.filter(r => r && typeof r.plainLyrics === "string" && r.plainLyrics.trim() && r.plainLyrics.length <= 100000)}]);
            searchResults=result.filter(r =>
                r && !r.instrumental &&
                H.norm(r.artistName)===H.norm(artist) &&
                H.norm(r.trackName)===H.norm(title) &&
                duration>0 && Number(r.duration)>0 &&
                Math.abs(Number(r.duration)-duration)<=5 &&
                typeof r.syncedLyrics==="string" &&
                r.syncedLyrics.length>0
            ).map(r => ({
                trackName:r.trackName,
                artistName:r.artistName,
                albumName:r.albumName,
                duration:r.duration,
                syncedLyrics:r.syncedLyrics
            }));

            searchTitle=title; searchArtist=artist;

            const best=H.choose(searchResults,artist,title,album,duration);
            if(best) {
                mode="synced"; plainGroups=[]; rows=best.rows; selectedCandidate=best.candidate; lyricCandidates=[best.candidate]; backend=2;
                lyrics=rows.map(r=>r.text); loading=false;
                console.info("CELESTE_LYRICS | found | "+rows.length+" lines | variant="+(index+1));
            } else { lookup(index+1,token); }
        };
        try {
            xhr.open("GET","https://lrclib.net/api/search?artist_name="+encodeURIComponent(artist)+"&track_name="+encodeURIComponent(title));
            deadline.restart(); xhr.send();
        } catch(e) { fail("request error"); }
    }
}
