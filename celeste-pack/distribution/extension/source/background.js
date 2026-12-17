const urls = ["https://www.deezer.com/*", "https://deezer.com/*"];
let last = null, lastSent = 0, busy = false, pending = false;
let status = {ok: false, error: "Initialisation"};
async function sync(force = false) {
  if (busy) { pending = pending || force; return status; }
  busy = true;
  try {
    const tabs = await browser.tabs.query({url: urls});
    const rows = await Promise.all(tabs.map(async tab => {
      try { return await browser.tabs.sendMessage(tab.id, {type:"read-media"}); }
      catch (_) { return null; }
    }));
    const tracks = [];
    for (const m of rows) {
      if (!m || m.error || !m.title || !m.artist) continue;
      const t = {title:m.title.trim(), artist:m.artist.trim(), album:(m.album || "").trim()};
      if (Object.values(t).some(v => v.length > 512)) continue;
      if (!tracks.some(x => JSON.stringify(x) === JSON.stringify(t))) tracks.push(t);
    }
    tracks.sort((a,b) => JSON.stringify(a).localeCompare(JSON.stringify(b)));
    const payload = {type:"metadata", tracks};
    if (tracks.length > 20 || new TextEncoder().encode(JSON.stringify(payload)).length > 16000) payload.tracks = [];
    const key = JSON.stringify(payload.tracks);
    if (force || key !== last || (payload.tracks.length && Date.now()-lastSent >= 30000)) {
      if (!force && status.ok === false && lastSent && Date.now()-lastSent < 5000) return status;
      lastSent = Date.now();
      const r = await browser.runtime.sendNativeMessage("com.celeste.mediabridge", payload);
      if (!r || !r.ok) throw new Error(r?.error || "Réponse invalide");
      last = key;
      status = {...r, updatedAt:new Date().toISOString()};
    }
  } catch(e) { status = {ok:false,error:String(e)}; }
  finally { busy = false; if (pending) { pending=false; sync(true); } }
  return status;
}
browser.runtime.onMessage.addListener((m,sender) => {
  if (sender.tab || !m) return;
  if (m.type === "bridge-sync") return sync(true);
  if (m.type === "bridge-status") return Promise.resolve(status);
});
sync(); setInterval(syncTick,1000);
function syncTick(){sync(false);}
