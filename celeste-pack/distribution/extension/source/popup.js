let busy = false;
async function refresh() {
 if (busy) return; busy = true;
 const status = document.getElementById('status'), results = document.getElementById('results');
 try {
  const tabs = await browser.tabs.query({url:['https://www.deezer.com/*','https://deezer.com/*']});
  const rows = await Promise.all(tabs.map(async tab => {
   try { const m = await browser.tabs.sendMessage(tab.id,{type:'read-media'}); return m || {error:'Pas de réponse'}; }
   catch(e){return {error:'Recharge la page Deezer puis réessaie.'};}
  }));
  results.replaceChildren(); status.textContent = tabs.length ? `${tabs.length} onglet(s) Deezer` : 'Aucun onglet Deezer détecté.';
  rows.forEach((m,i)=>{const a=document.createElement('article'); a.textContent=m.error ? `Onglet ${i+1} : ${m.error}` : `Onglet ${i+1}\nTitre : ${m.title || '—'}\nArtiste : ${m.artist || '—'}\nAlbum : ${m.album || '—'}\nLecture : gérée par Waku`;results.append(a);});
 } catch(e){status.textContent=String(e);} finally {busy=false;}
}
document.getElementById('refresh').addEventListener('click',refresh);
refresh(); setInterval(refresh,1000);
