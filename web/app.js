/* WallFrames (merge step 3), rebuilt on the Screens core from the home PHP copy (formerly services/photos/shows/wallframes;
   replaced 2026-12-03, in git history). Same
   wall and the same bar: album list with "All pictures" first, in order or random, full screen, settings (movement,
   motion speed, lifetime, prints on screen, upright photo size), a link to the album (?album_id=). What changed:
   - Piwigo is read straight from its ws.php by the browser (core pictures.piwigo), so albums.php, feed.php and the
     PHP proxy are gone; Piwigo allows this page's address to read it (deploy/photos.yml);
   - the Piwigo address is a setting, by default this page's own host (Piwigo on port 80 beside it);
   - the settings of the old copy (localStorage `wallframes-settings-v2`, same address) are taken over once;
   - the link is copied without navigator.clipboard, which plain http doesn't have; it stays awake once tapped.
   Kept from the home copy: Piwigo down means "trying again in a minute", the list is re-read every 30 minutes, and
   a picture that won't load is skipped. No text on or around a picture. (Claude Sonnet 5.5, 2026-12-03) */
(function (S) {
  'use strict';
  const $ = function (id) { return document.getElementById(id); };
  const store = S.store('wall');
  const ALL = 0, RETRY_MS = 60 * 1000, REFRESH_MS = 30 * 60 * 1000;
  const D = S.engines.prints.DEFAULTS;

  /* ---- Settings ---- */
  const DEFAULTS = { albumId: ALL, order: 'sequential', piwigo: '', intervalSec: D.intervalMs / 1000,
    lifetimeSec: D.lifetimeMs / 1000, frames: D.frames, zoomSpeed: D.zoomSpeed, portraitScale: D.portraitScale,
    movement: D.movement };
  function fromOldCopy() {
    try {
      const o = JSON.parse(localStorage.getItem('wallframes-settings-v2') || 'null');
      if (!o) return {};
      return { albumId: o.albumId, order: o.playMode, intervalSec: o.interval, lifetimeSec: o.lifetime,
        frames: o.frames, zoomSpeed: o.zoomSpeed, portraitScale: o.portraitScale, movement: o.movementAmount };
    } catch (e) { return {}; }
  }
  const saved = store.get('settings', null);
  let settings = Object.assign({}, DEFAULTS, saved || fromOldCopy());
  Object.keys(settings).forEach(function (k) { if (settings[k] === undefined || settings[k] === null) settings[k] = DEFAULTS[k]; });
  function save() { store.set('settings', settings); }
  function engineOptions() {
    return { frames: settings.frames, intervalMs: settings.intervalSec * 1000, lifetimeMs: settings.lifetimeSec * 1000,
      zoomSpeed: settings.zoomSpeed, portraitScale: settings.portraitScale, movement: settings.movement };
  }

  /* Where Piwigo is: the setting, else ?piwigo=, else this page's host on port 80. A page opened from a file has none. */
  function piwigoBase() {
    const q = new URLSearchParams(location.search).get('piwigo');
    if (settings.piwigo) return settings.piwigo;
    if (q) return q;
    return /^https?:$/.test(location.protocol) ? location.protocol + '//' + location.hostname : '';
  }

  /* ---- Album in the address, as before ---- */
  function albumFromUrl() {
    const v = new URLSearchParams(location.search).get('album_id');
    const n = v === null ? NaN : parseInt(v, 10);
    return Number.isNaN(n) ? null : n;
  }
  function putAlbumInUrl(id) {
    const params = new URLSearchParams(location.search);
    params.set('album_id', String(id));
    try { history.replaceState(null, '', location.pathname + '?' + params.toString() + location.hash); } catch (e) { /* file */ }
    $('link').textContent = location.href;
  }

  /* ---- The wall ---- */
  const playlist = S.pictures.Playlist(settings.order === 'random' ? 'random' : 'sequential');
  const engine = S.engines.prints($('wall'), playlist, engineOptions());
  let albums = [], started = false, retry = null, refresher = null;
  const title = function (text) { $('album-title').textContent = text; };
  function albumLabel(id) {
    if (id === ALL) return 'All pictures';
    const a = albums.find(function (x) { return x.id === id; });
    return a ? a.label : 'Album #' + id;
  }

  function loadAlbum() {
    clearTimeout(retry);
    const base = piwigoBase();
    if (!base) { title('Set the Piwigo address in Settings'); $('loading').classList.add('done'); return Promise.resolve(); }
    return S.pictures.piwigo(base).pictures(settings.albumId).then(function (records) {
      if (!records.length) throw new Error('no pictures');
      playlist.set(records);
      title(albumLabel(settings.albumId));
      $('loading').classList.add('done');
      if (!started) { engine.start(); started = true; } else engine.refresh();
      clearInterval(refresher);
      refresher = setInterval(function () {
        /* The half-hourly re-read: new pictures join; a failed read keeps what is here. */
        S.pictures.piwigo(piwigoBase()).pictures(settings.albumId).then(function (r) {
          if (r.length) { playlist.set(r); engine.refresh(); }
        }, function () { /* keep the wall as it is */ });
      }, REFRESH_MS);
    }).catch(function () {
      title('Album load failed: trying again in a minute');
      $('loading').classList.add('done');
      retry = setTimeout(loadAlbum, RETRY_MS);
    });
  }
  /* None of the album's pictures would load: say so (the engine keeps trying at each turn). */
  setInterval(function () { if (playlist.allBad) title('None of these pictures would load'); }, 5000);

  function loadAlbums() {
    const base = piwigoBase();
    if (!base) return loadAlbum();
    return S.pictures.piwigo(base).albums().then(function (list) {
      albums = list;
      const sel = $('album');
      sel.textContent = '';
      sel.appendChild(S.el('option', { value: String(ALL), text: 'All pictures' }));
      list.forEach(function (a) { sel.appendChild(S.el('option', { value: String(a.id), text: a.label })); });
      const fromUrl = albumFromUrl();
      let id = fromUrl !== null ? fromUrl : settings.albumId;
      if (id !== ALL && !list.some(function (a) { return a.id === id; })) id = ALL;
      settings.albumId = id; save();
      sel.value = String(id);
      putAlbumInUrl(id);
      return loadAlbum();
    }, function () {
      title('Album load failed: trying again in a minute');
      $('loading').classList.add('done');
      setTimeout(loadAlbums, RETRY_MS);
    });
  }

  /* ---- The bar ---- */
  $('album').addEventListener('change', function (e) {
    const id = parseInt(e.target.value, 10);
    if (Number.isNaN(id)) return;
    settings.albumId = id; save(); putAlbumInUrl(id);
    engine.stop(); started = false;
    $('loading').classList.remove('done');
    loadAlbum();
  });
  function showOrder() {
    $('order').textContent = settings.order === 'random' ? 'Random' : 'In order';
    $('order').classList.toggle('active', settings.order === 'random');
  }
  $('order').addEventListener('click', function () {
    settings.order = settings.order === 'random' ? 'sequential' : 'random';
    save(); showOrder(); playlist.setOrder(settings.order);
  });
  $('fullscreen').addEventListener('click', function () { S.toggleFullscreen(); });

  /* ---- Settings ---- */
  const FIELDS = [['movement', 'movement', 0, 5], ['speed', 'zoomSpeed', 0.3, 3], ['lifetime', 'lifetimeSec', 1, 3600],
    ['frames', 'frames', 1, 30], ['portrait', 'portraitScale', 0.3, 1]];
  function openSettings(open) {
    $('settings').hidden = !open;
    $('open-settings').setAttribute('aria-expanded', String(open));
    if (!open) return;
    FIELDS.forEach(function (f) { $(f[0]).value = settings[f[1]]; });
    $('piwigo').value = settings.piwigo;
    $('piwigo').placeholder = piwigoBase() || 'http://photos.local';
    $('link').textContent = location.href;
  }
  $('open-settings').addEventListener('click', function () { openSettings($('settings').hidden); });
  $('close-settings').addEventListener('click', function () { openSettings(false); });
  $('apply').addEventListener('click', function () {
    FIELDS.forEach(function (f) {
      const n = parseFloat($(f[0]).value);
      settings[f[1]] = Number.isNaN(n) ? DEFAULTS[f[1]] : Math.min(f[3], Math.max(f[2], f[1] === 'frames' ? Math.round(n) : n));
    });
    const newBase = $('piwigo').value.trim();
    const baseChanged = newBase !== settings.piwigo;
    settings.piwigo = newBase;
    save();
    openSettings(false);
    engine.setOptions(engineOptions());
    if (baseChanged) { engine.stop(); started = false; loadAlbums(); }
  });
  /* Plain http has no navigator.clipboard: the core copies the old way there. The link is on screen besides. */
  $('copy-link').addEventListener('click', function () {
    S.copyText(location.href).then(function (ok) {
      $('copy-link').textContent = ok ? 'Copied' : 'Copy failed';
      setTimeout(function () { $('copy-link').textContent = 'Copy link'; }, 1500);
    });
  });

  /* ---- Screen ---- */
  S.idleChrome(2500);
  const awake = S.stayAwake();
  document.addEventListener('pointerdown', function () { awake.enable(); }, { once: true });
  awake.enable();

  /* ---- Go ---- */
  showOrder();
  loadAlbums();
  S.wall = { engine: engine, playlist: playlist, settings: function () { return settings; } };  // for tests
})(window.Screens);
