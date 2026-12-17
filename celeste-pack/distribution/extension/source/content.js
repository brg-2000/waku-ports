browser.runtime.onMessage.addListener(message => {
  if (message.type !== 'read-media') return;
  try {
    const session = window.wrappedJSObject.navigator.mediaSession;
    const m = session.metadata;
    return Promise.resolve({title: m ? String(m.title || '') : '', artist: m ? String(m.artist || '') : '', album: m ? String(m.album || '') : ''});
  } catch (e) { return Promise.resolve({error: String(e)}); }
});
