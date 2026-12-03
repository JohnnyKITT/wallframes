/* Screens core: the prints engine, WallFrames' table of prints (merge step 3). Overlapping white-bordered pictures,
   each tilted up to 18°, each slowly zooming and drifting (Ken Burns, 22 s back and forth); every `intervalMs` one
   print whose lifetime (±40 %) is up fades out and comes back somewhere else with the next picture.

   Ported from WallFrames' assets/js/app.js (site upstream 60d9a36, plus the home copy's fixes of 2026-12-03), with
   its numbers unchanged: width 50–70 % of the screen, centre within ±30 % / ±25 % of the middle, portrait pictures
   narrower (portraitScale) and zoomed out (0.78→0.88 against 1.04→1.10), a picture too tall for the screen made
   narrower still, the swap held 900 ms so the old picture is gone before the new one shows (the ghost-flicker fix).
   What the home copy learned is kept: a frame is shaped from the record's size before its picture loads, a picture
   that won't load is skipped (three tries, then the frame waits for the next turn), and no picture is on the wall
   twice while there are enough. Nothing is ever written on or around a print (Andy, 2026-12-02).
   Reads Screens.pictures records through a Playlist, so any source can feed it. CSS: engine-prints.css.
   It needs nothing else from the core (no Screens.el), so another project can take this file, its CSS and a
   playlist alone: offered to Skippy's Calendar's Photos screen (DS-6). For that screen it can pause (the board's
   pause, a zoomed print) and report a tapped print (opts.onTap). (Claude Sonnet 5.5, 2026-12-03) */
(function (S) {
  'use strict';
  S.engines = S.engines || {};

  const DEFAULTS = { frames: 7, intervalMs: 4000, lifetimeMs: 20000, zoomSpeed: 1, portraitScale: 0.6, movement: 1,
    onTap: null };   // onTap(record, printElement): makes prints tappable
  const clamp = function (n, lo, hi) { return Math.min(hi, Math.max(lo, n)); };

  /* box: the element to fill. playlist: a Screens.pictures.Playlist. opts: DEFAULTS' names. */
  S.engines.prints = function (box, playlist, opts) {
    const o = Object.assign({}, DEFAULTS, opts || {});
    let frames = [], z = 1, timer = null, running = false, paused = false;

    function place() {
      const vw = window.innerWidth || 1920;
      return {
        width: vw * (0.5 + Math.random() * 0.2),
        left: 50 + (Math.random() * 2 - 1) * 30,
        top: 50 + (Math.random() * 2 - 1) * 25,
        angle: (Math.random() * 2 - 1) * 18,
      };
    }
    function expiry() { return Date.now() + o.lifetimeMs + (Math.random() * 2 - 1) * o.lifetimeMs * 0.4; }

    function motion(inner, angle) {
      const base = 5 * o.movement;
      const r = function () { return ((Math.random() * 2 - 1) * base) + '%'; };
      inner.style.setProperty('--tilt', angle + 'deg');
      inner.style.setProperty('--zoomStart', '1.04');
      inner.style.setProperty('--zoomEnd', '1.10');
      inner.style.setProperty('--panStartX', r()); inner.style.setProperty('--panStartY', r());
      inner.style.setProperty('--panEndX', r()); inner.style.setProperty('--panEndY', r());
      inner.style.animationDuration = (22 / (o.zoomSpeed || 1)) + 's';
    }
    /* Portrait pictures narrower and zoomed out; anything that would run off the screen narrower still. */
    function shape(frame, w, h) {
      if (!w || !h) return;
      const inner = frame.firstChild;
      let width = parseFloat(frame.dataset.baseWidth) || 0;
      if (h > w) {
        inner.style.setProperty('--zoomStart', '0.78');
        inner.style.setProperty('--zoomEnd', '0.88');
        width *= o.portraitScale;
      } else {
        inner.style.setProperty('--zoomStart', '1.04');
        inner.style.setProperty('--zoomEnd', '1.10');
      }
      const border = 24, tallest = (window.innerHeight || 1080) * 0.93;
      if ((width - border) * (h / w) > tallest) width = tallest * (w / h) + border;
      frame.style.width = width + 'px';
    }
    function position(frame) {
      const p = place();
      frame.style.width = p.width + 'px';
      frame.dataset.baseWidth = String(p.width);
      frame.style.left = p.left + '%';
      frame.style.top = p.top + '%';
      frame.style.zIndex = String(++z);
      motion(frame.firstChild, p.angle);
    }

    /* The next picture for a print, in playlist order: first one no print shows; else the picture the print being
       recycled (`own`) already had, laid again somewhere new (fewer pictures than prints: the board's rule); else,
       only if nothing else is left, one another print shows. Null when none loads. */
    function nextRecord(own) {
      const ownId = own ? own.dataset.id : null;
      const others = new Set(frames.filter(function (f) { return f !== own; }).map(function (f) { return f.dataset.id; }));
      let mine = null, shared = null;
      for (let i = 0; i < Math.max(1, playlist.size); i++) {
        const r = playlist.next();
        if (!r) break;
        if (others.has(r.id)) { shared = shared || r; continue; }
        if (r.id === ownId) { mine = r; continue; }
        return r;
      }
      return mine || shared;
    }

    /* Loads `record` off screen, then shows it in `frame`; a failure tries up to three more, then the frame waits. */
    function fill(frame, record, tries) {
      if (!record) { frame.dataset.id = ''; frame.dataset.expireAt = '1'; return; }
      frame.dataset.id = record.id;
      shape(frame, record.width, record.height);
      const probe = new Image();
      probe.onload = function () {
        const img = frame.querySelector('img');
        img.src = record.url;
        frame.dataset.url = record.url;
        shape(frame, probe.naturalWidth, probe.naturalHeight);
        requestAnimationFrame(function () { frame.classList.add('is-in'); });
      };
      probe.onerror = function () {
        playlist.markBad(record);
        if (tries > 0) fill(frame, nextRecord(frame), tries - 1);
        else { frame.dataset.id = ''; frame.dataset.expireAt = '1'; }
      };
      probe.src = record.url;
      frame.dataset.expireAt = String(expiry());
    }

    function makeFrame(record) {
      const frame = document.createElement('div'), inner = document.createElement('div'), img = document.createElement('img');
      frame.className = 'print'; inner.className = 'print-inner'; img.alt = '';
      inner.appendChild(img); frame.appendChild(inner);
      if (o.onTap) {
        frame.classList.add('is-tappable');
        frame.addEventListener('click', function () {
          const id = frame.dataset.id;
          if (id && frame.dataset.url) o.onTap({ id: id, url: frame.dataset.url }, frame);
        });
      }
      position(frame);
      box.appendChild(frame);
      frames.push(frame);
      fill(frame, record, 3);
    }

    /* The old picture fades (800 ms), then 900 ms later the frame moves and takes the next one. */
    function recycle(frame) {
      frame.classList.remove('is-in');
      setTimeout(function () {
        if (!running) return;
        position(frame);
        fill(frame, nextRecord(frame), 3);
      }, 900);
    }

    function turn() {
      if (!frames.length || paused) return;
      const now = Date.now();
      const due = frames.filter(function (f) { const t = +f.dataset.expireAt; return t && t <= now; });
      if (due.length) recycle(due[Math.floor(Math.random() * due.length)]);
    }

    /* Brings the wall up to `frames` prints (or as many as there are pictures). */
    function fillUp() {
      const want = clamp(o.frames, 1, Math.max(1, playlist.size));
      while (frames.length < want && playlist.size) {
        const r = nextRecord();
        if (!r) break;
        makeFrame(r);
      }
    }

    return {
      start() {
        if (running) return;
        running = true;
        fillUp();
        timer = setInterval(turn, o.intervalMs);
      },
      /* Hold the wall as it is (no print is swapped) and go on; the drift keeps moving. */
      pause() { paused = true; },
      resume() { paused = false; },
      get paused() { return paused; },
      stop() {
        running = false; paused = false; clearInterval(timer);
        frames.forEach(function (f) { f.remove(); });
        frames = []; z = 1;
      },
      /* The playlist has a new list: keep the wall, add prints if it was short. */
      refresh() { if (running) fillUp(); },
      /* New settings: the wall is laid again. */
      setOptions(next) {
        Object.assign(o, next || {});
        if (running) { this.stop(); this.start(); }
      },
      get options() { return Object.assign({}, o); },
      get count() { return frames.length; },
    };
  };
  S.engines.prints.DEFAULTS = DEFAULTS;
})(window.Screens = window.Screens || {});
