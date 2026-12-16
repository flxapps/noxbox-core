// Everything that touches a key. Runs on a worker made from this text, or on the
// page if a browser will not start one. The page gets names and dates to show,
// and bytes, never a key. Items are known to the page by a handle that stays the
// same when the manifest is read again, so a list that grew keeps its places.
'use strict';
(function (scope) {
  const isWorker = typeof document === 'undefined';
  const sodium = scope.sodium;
  const send = isWorker
    ? (message, transfer) => scope.postMessage(message, transfer || [])
    : (message) => scope.__coreOut(message);

  const NAME = /^[0-9a-f]{32}$/;
  const FIELD = /^[A-Za-z0-9-]{1,64}$/;
  const AEAD_TAG = 16;
  const BLOB_HEADER = 25;
  const CHUNK_HEADER = 24;
  const V1_CHUNK = 1024 * 1024;
  const V1_FRAME = V1_CHUNK + 17;
  const RETRIES = 4;
  const SEAL_PIECE = 1024 * 1024;
  const CHUNKS_KEPT = 6;

  let base = '';
  let linkId = '';
  let linkKey = null;
  let salt = null;
  let lock = null;
  let items = new Map();
  const handles = new Map();
  let nextHandle = 0;
  let add = null;
  // The manifest's ETag and expiry as last opened, so a poll can ask whether
  // it changed and get a 304 instead of the whole list again.
  let manifestTag = null;
  let manifestExpiresMs = null;
  const fileKeys = new Map();
  const streams = new Map();
  const heads = new Map();
  const chunks = new Map();

  const utf8 = new TextEncoder();
  const fromB64 = (text) => sodium.from_base64(text, sodium.base64_variants.ORIGINAL);
  const fromB64Url = (text) => sodium.from_base64(text, sodium.base64_variants.URLSAFE_NO_PADDING);
  const toB64Url = (bytes) => sodium.to_base64(bytes, sodium.base64_variants.URLSAFE_NO_PADDING);

  const request = (path, options) => fetch(base + path, Object.assign({
    credentials: 'omit',
    redirect: 'error',
    referrerPolicy: 'no-referrer',
  }, options));

  // What an answer about something the link should hold means. A bucket answers
  // 403 for a key that does not exist when nobody may list it.
  const isGone = (status) => status === 403 || status === 404;

  class GoneError extends Error {}
  class DamagedError extends Error {}

  function openBlob(bytes, key, ad) {
    if (bytes.length < BLOB_HEADER + AEAD_TAG || bytes[0] !== 1) throw new Error('blob');
    return sodium.crypto_aead_xchacha20poly1305_ietf_decrypt(
      null, bytes.subarray(BLOB_HEADER), utf8.encode(ad), bytes.subarray(1, BLOB_HEADER), key);
  }

  function unwrap(wrapped, key) {
    return sodium.crypto_secretbox_open_easy(fromB64(wrapped.c), fromB64(wrapped.n), key);
  }

  function fileKeyOf(i) {
    let key = fileKeys.get(i);
    if (!key) {
      key = unwrap(items.get(i).k, linkKey);
      fileKeys.set(i, key);
    }
    return key;
  }

  function forget(i) {
    fileKeys.delete(i);
    heads.delete(i);
    for (const at of chunks.keys()) {
      if (at.startsWith(i + '/')) chunks.delete(at);
    }
  }

  // ---- manifest and lock

  function init(message) {
    base = message.base;
    linkId = message.linkId;
    linkKey = message.key ? fromB64Url(message.key) : null;
    salt = message.salt ? fromB64Url(message.salt) : null;
    return { status: 'ok' };
  }

  async function fetchLock() {
    let res;
    try {
      res = await request(linkId + '/lock', { cache: 'no-store' });
    } catch (_) {
      return { status: 'network' };
    }
    if (isGone(res.status)) return { status: 'gone' };
    if (!res.ok) return { status: 'network' };
    try {
      lock = JSON.parse(new TextDecoder().decode(await res.arrayBuffer()));
      const fits = lock && lock.v === 1 && lock.alg === 'argon2id13' &&
        Number.isInteger(lock.ops) && lock.ops >= 1 && lock.ops <= 16 &&
        Number.isInteger(lock.mem) && lock.mem >= 8192 && lock.mem <= 512 * 1024 * 1024 &&
        typeof lock.n === 'string' && typeof lock.c === 'string';
      if (!fits) throw new Error('lock');
    } catch (_) {
      return { status: 'gone' };
    }
    return { status: 'ok' };
  }

  // What the page keeps in this tab's session storage after a right password is
  // the link key itself: it opens this link and nothing else, and the tab already
  // holds everything it opened.
  function unlock(message) {
    let wrapping;
    try {
      wrapping = sodium.crypto_pwhash(
        32, utf8.encode(message.password), salt, lock.ops, lock.mem,
        sodium.crypto_pwhash_ALG_ARGON2ID13);
    } catch (_) {
      return { status: 'memory' };
    }
    try {
      linkKey = unwrap(lock, wrapping);
    } catch (_) {
      return { status: 'wrong' };
    }
    return { status: 'ok', remember: toB64Url(linkKey) };
  }

  function remembered(message) {
    try {
      const key = fromB64Url(String(message.token || ''));
      if (key.length !== 32) return { status: 'bad' };
      linkKey = key;
      return { status: 'ok' };
    } catch (_) {
      return { status: 'bad' };
    }
  }

  const text = (value, limit) => typeof value === 'string' ? value.slice(0, limit) : null;
  const count = (value) => typeof value === 'number' && Number.isFinite(value) && value >= 0 ? value : 0;
  const instant = (value) => typeof value === 'number' && Number.isFinite(value) ? value : null;

  // Crop, straighten, brightness and tone the owner made, as the app writes
  // them: the crop 0 to 1 of the straightened frame, degrees, a brightness from
  // -1 to 1, the tone's values from -1 to 1 and denoise, sharpen and the light
  // on faces from 0 to 1 under short keys, with the faces' boxes. Numbers out
  // of range are held to it, anything else is no edit.
  const TONE_KEYS = [['ex', 'exposure'], ['bk', 'blacks'], ['wh', 'whites'],
    ['ct', 'contrast'], ['hi', 'highlights'], ['sh', 'shadows'], ['wa', 'warmth'],
    ['ti', 'tint'], ['sa', 'saturation'], ['vb', 'vibrance'], ['cl', 'clarity'],
    ['sk', 'sky']];
  const DETAIL_KEYS = [['dn', 'denoise'], ['sp', 'sharpen']];
  const MOST_FACES = 8;

  // Face boxes as the app writes them, [x, y, w, h] shares of the picture; a
  // box out of it or of no size is left out, and past MOST_FACES the
  // smallest.
  function cleanFaces(raw) {
    if (!Array.isArray(raw)) return [];
    const boxes = [];
    for (const v of raw) {
      if (!Array.isArray(v) || v.length !== 4) continue;
      if (!v.every((n) => typeof n === 'number' && Number.isFinite(n))) continue;
      const [x, y, w, h] = v;
      if (!(w > 0 && h > 0) || x < 0 || y < 0 || x + w > 1.001 || y + h > 1.001) continue;
      boxes.push({ x, y, w, h });
    }
    if (boxes.length <= MOST_FACES) return boxes;
    const kept = new Set([...boxes].sort((a, b) => b.w * b.h - a.w * a.h).slice(0, MOST_FACES));
    return boxes.filter((f) => kept.has(f));
  }

  function cleanEdit(raw) {
    if (!raw || typeof raw !== 'object') return null;
    const clamp = (v, lo, hi) => Math.min(hi, Math.max(lo, v));
    const number = (v) => typeof v === 'number' && Number.isFinite(v) ? v : 0;
    let c = [0, 0, 1, 1];
    if (Array.isArray(raw.c) && raw.c.length === 4 &&
        raw.c.every((v) => typeof v === 'number' && Number.isFinite(v))) {
      const [l, t, r, b] = raw.c.map((v) => clamp(v, 0, 1));
      if (r - l >= 0.02 && b - t >= 0.02) c = [l, t, r, b];
    }
    const a = clamp(number(raw.a), -45, 45);
    const b = clamp(number(raw.b), -1, 1);
    let tone = null;
    if (raw.t && typeof raw.t === 'object') {
      const values = {};
      for (const [key, name] of TONE_KEYS) values[name] = clamp(number(raw.t[key]), -1, 1);
      for (const [key, name] of DETAIL_KEYS) values[name] = clamp(number(raw.t[key]), 0, 1);
      const faces = cleanFaces(raw.t.fb);
      values.faceLight = faces.length > 0 ? clamp(number(raw.t.fl), 0, 1) : 0;
      if (Object.values(values).some((v) => v !== 0)) {
        tone = Object.assign(values, { faces: values.faceLight > 0 ? faces : [] });
      }
    }
    const whole = c[0] === 0 && c[1] === 0 && c[2] === 1 && c[3] === 1;
    return whole && a === 0 && b === 0 && !tone ? null : { c, a, b, t: tone };
  }

  // What the owner's app tells about a file when the link shows details: the
  // zone of its date, camera, lens, exposure and a place by name, never where
  // exactly. A field of the wrong type or out of its range is left out, a
  // version this page does not know is left out whole.
  function cleanMd(raw) {
    if (!raw || typeof raw !== 'object' || Array.isArray(raw) || raw.v !== 1) return null;
    const md = {};
    const words = (v) => {
      if (typeof v !== 'string') return null;
      const clean = v.replace(/[\u0000-\u001f\u007f\u202a-\u202e\u2066-\u2069]/g, '').trim().slice(0, 100);
      return clean || null;
    };
    const within = (v, lo, hi) => typeof v === 'number' && Number.isFinite(v) && v >= lo && v <= hi ? v : null;
    if (Number.isInteger(raw.tz) && Math.abs(raw.tz) <= 1080) md.tz = raw.tz;
    for (const key of ['make', 'model', 'lens', 'place']) {
      const value = words(raw[key]);
      if (value) md[key] = value;
    }
    const f = within(raw.f, 0.5, 64);
    if (f !== null) md.f = f;
    const exp = within(raw.exp, 1e-6, 3600);
    if (exp !== null) md.exp = exp;
    if (Number.isInteger(raw.iso) && raw.iso >= 1 && raw.iso <= 1e7) md.iso = raw.iso;
    const mm = within(raw.mm, 0.5, 5000);
    if (mm !== null) md.mm = mm;
    // Both or neither: half a position is no place.
    const lat = within(raw.lat, -90, 90);
    const lon = within(raw.lon, -180, 180);
    if (lat !== null && lon !== null) {
      md.lat = lat;
      md.lon = lon;
    }
    return Object.keys(md).length ? md : null;
  }

  // The manifest comes from the bucket. Nothing in it is trusted to have a shape
  // or to be a key the page may fetch.
  function cleanItem(raw) {
    if (!raw || typeof raw !== 'object' || typeof raw.id !== 'string' || !raw.k ||
        typeof raw.k.n !== 'string' || typeof raw.k.c !== 'string') {
      return null;
    }
    const name = (value) => typeof value === 'string' && NAME.test(value) ? value : null;
    return {
      id: raw.id,
      k: raw.k,
      s: name(raw.s),
      l: name(raw.l),
      o: name(raw.o),
      e: raw.e === 1 ? 1 : 2,
      kind: raw.kind === 'video' ? 'video' : 'image',
      mime: text(raw.mime, 100),
      fileName: text(raw.fileName, 500),
      captureMs: instant(raw.captureMs),
      caption: text(raw.caption, 5000),
      w: count(raw.w),
      h: count(raw.h),
      dur: count(raw.dur),
      r: raw.r === 1 || raw.r === 2 || raw.r === 3 ? raw.r : 0,
      ed: raw.kind === 'video' ? null : cleanEdit(raw.ed),
      size: count(raw.size),
      sBytes: count(raw.sBytes),
      lBytes: count(raw.lBytes),
      oBytes: count(raw.oBytes),
      // The ids visitors' pages gave the uploads this file came from, so each
      // page can tell its own photos once they are in. The same photo from
      // several visitors is one file with several ids.
      up: Array.isArray(raw.up)
        ? raw.up.filter((s) => typeof s === 'string' && NAME.test(s)).slice(0, 20)
        : typeof raw.up === 'string' && NAME.test(raw.up) ? [raw.up] : [],
      md: cleanMd(raw.md),
    };
  }

  // Uploads from visitors, when the owner allows them: a public key of this link
  // alone and a signed form that lets a browser put objects under the prefix.
  function cleanAdd(raw) {
    if (!raw || typeof raw !== 'object' || typeof raw.pk !== 'string') return null;
    if (raw.prefix !== 'inbox/' + linkId + '/') return null;
    if (!raw.fields || typeof raw.fields !== 'object') return null;
    const untilMs = instant(raw.untilMs);
    const maxBytes = count(raw.maxBytes);
    if (untilMs === null || maxBytes < 1) return null;
    let pk;
    try {
      pk = fromB64Url(raw.pk);
    } catch (_) {
      return null;
    }
    if (pk.length !== sodium.crypto_box_PUBLICKEYBYTES) return null;
    const fields = [];
    for (const [key, value] of Object.entries(raw.fields).slice(0, 24)) {
      if (!FIELD.test(key) || typeof value !== 'string' || value.length > 8192) return null;
      if (key === 'key' || key === 'file') continue;
      fields.push([key, value]);
    }
    if (!fields.some(([key]) => key === 'policy')) return null;
    // How many uploads wait for the owner, as of the owner's last look, and
    // whether what arrives joins the album without asking. Both may be missing.
    const waiting = Number.isInteger(raw.waiting) && raw.waiting >= 0 ? raw.waiting : 0;
    return { pk, prefix: raw.prefix, fields, maxBytes, untilMs, waiting, auto: raw.auto === true };
  }

  // With ifChanged, 'same' when the manifest is the one last opened. A first
  // load never asks that, so it always gets the list.
  async function openManifest(message) {
    const tag = message && message.ifChanged ? manifestTag : null;
    let res;
    try {
      res = await request(linkId + '/manifest', {
        cache: 'no-store',
        headers: tag ? { 'If-None-Match': tag } : {},
      });
    } catch (_) {
      return { status: 'network' };
    }
    if (tag && res.status === 304) {
      if (manifestExpiresMs !== null && manifestExpiresMs <= Date.now()) return { status: 'expired' };
      return { status: 'same' };
    }
    // Whatever else comes back, the next poll asks without a condition, so a
    // provider that answers one wrongly costs a single full read.
    manifestTag = null;
    if (isGone(res.status)) return { status: 'gone' };
    if (!res.ok) return { status: 'network' };
    let doc;
    try {
      const sealed = new Uint8Array(await res.arrayBuffer());
      const plain = openBlob(sealed, linkKey, 'links/' + linkId + '/manifest');
      doc = JSON.parse(new TextDecoder().decode(plain));
    } catch (_) {
      // A key that no longer opens it: the link was given a password since.
      return { status: 'gone' };
    }
    if (!doc || typeof doc !== 'object' || !Array.isArray(doc.items)) return { status: 'gone' };
    if (typeof doc.v !== 'number' || doc.v > 1) return { status: 'newer' };
    if (typeof doc.expiresMs === 'number' && doc.expiresMs <= Date.now()) return { status: 'expired' };
    const etag = res.headers.get('ETag');

    const fresh = new Map();
    const positions = new Map();
    doc.items.slice(0, 200000).forEach((raw, at) => {
      const item = cleanItem(raw);
      if (!item) return;
      let handle = handles.get(item.id);
      if (handle === undefined) {
        handle = nextHandle++;
        handles.set(item.id, handle);
      }
      positions.set(at, handle);
      if (fresh.has(handle)) return;
      const old = items.get(handle);
      if (old && (old.k.c !== item.k.c || old.o !== item.o || old.e !== item.e)) forget(handle);
      fresh.set(handle, item);
    });
    for (const handle of items.keys()) {
      if (!fresh.has(handle)) forget(handle);
    }
    items = fresh;
    add = cleanAdd(doc.add);

    const rawSections = Array.isArray(doc.sections) ? doc.sections.slice(0, 5000) : [];
    const sections = [];
    for (const raw of rawSections) {
      if (!raw || !Array.isArray(raw.items)) continue;
      const list = [];
      for (const at of raw.items) {
        if (positions.has(at)) list.push(positions.get(at));
      }
      sections.push({ title: text(raw.title, 300), items: list });
    }
    if (sections.length === 0) {
      sections.push({ title: null, items: [...items.keys()] });
    }
    const shown = [];
    for (const [handle, item] of items) {
      shown.push({
        i: handle,
        kind: item.kind,
        mime: item.mime,
        fileName: item.fileName,
        captureMs: item.captureMs,
        caption: item.caption,
        w: item.w,
        h: item.h,
        dur: item.dur,
        r: item.r,
        ed: item.ed,
        size: item.size,
        lBytes: item.lBytes,
        oBytes: item.oBytes,
        hasS: item.s !== null,
        hasL: item.l !== null,
        hasO: item.o !== null,
        // Read in parts as a video plays. A v1 original has to be read whole.
        ranged: item.o !== null && item.e === 2,
        up: item.up,
        md: item.md,
        // Show details: what the panel shows also goes into the photos saved.
        details: doc.details === true,
      });
    }
    manifestTag = etag;
    manifestExpiresMs = instant(doc.expiresMs);
    return {
      status: 'ok',
      manifest: {
        title: text(doc.title, 300) || '',
        originals: doc.originals === true,
        expiresMs: instant(doc.expiresMs),
        details: doc.details === true,
        sections,
        items: shown,
        add: add
          ? { fields: add.fields, maxBytes: add.maxBytes, untilMs: add.untilMs, waiting: add.waiting, auto: add.auto }
          : null,
      },
    };
  }

  // ---- previews

  async function preview(message) {
    const item = items.get(message.i);
    const slot = message.slot === 'l' ? 'l' : 's';
    const name = item && item[slot];
    if (!name) return { status: 'none' };
    let res;
    try {
      res = await request(linkId + '/' + name);
    } catch (_) {
      return { status: 'network' };
    }
    if (!res.ok) return { status: isGone(res.status) ? 'none' : 'network' };
    try {
      const sealed = new Uint8Array(await res.arrayBuffer());
      const ad = 'files/' + item.id + (slot === 'l' ? '/thumb_l' : '/thumb_s');
      const bytes = openBlob(sealed, fileKeyOf(message.i), ad);
      return { status: 'ok', bytes, transfer: [bytes.buffer] };
    } catch (_) {
      return { status: 'none' };
    }
  }

  // ---- v2 chunks: each one opens on its own

  function parseHeader(header) {
    const magic = header[0] === 0x4f && header[1] === 0x42 && header[2] === 0x46 && header[3] === 0x32;
    const log2 = header[5];
    if (!magic || header[4] !== 2 || log2 < 4 || log2 > 24 || (header[6] & ~1) !== 0 || header[7] !== 0) {
      throw new DamagedError();
    }
    return {
      header: header.slice(0, CHUNK_HEADER),
      prefix: header.slice(8, CHUNK_HEADER),
      padded: (header[6] & 1) !== 0,
      chunk: 2 ** log2,
      frame: 2 ** log2 + AEAD_TAG,
    };
  }

  // Chunk [index] of a v2 original. The last one carries zero padding and the
  // padding's length, which come off here.
  function openChunk(layout, key, index, frame, isFinal) {
    const tail = new Uint8Array(8);
    const tailView = new DataView(tail.buffer);
    tailView.setUint32(0, index, true);
    tailView.setUint32(4, isFinal ? 1 : 0, true);
    const nonce = new Uint8Array(24);
    nonce.set(layout.prefix);
    nonce.set(tail, 16);
    const ad = new Uint8Array(CHUNK_HEADER + 8);
    ad.set(layout.header);
    ad.set(tail, CHUNK_HEADER);
    const length = frame.length - AEAD_TAG;
    if (isFinal ? length < 4 || length > layout.chunk + 3 : length !== layout.chunk) throw new DamagedError();
    let plain;
    try {
      plain = sodium.crypto_aead_xchacha20poly1305_ietf_decrypt(null, frame, ad, nonce, key);
    } catch (_) {
      throw new DamagedError();
    }
    if (!isFinal) return plain;
    const pad = new DataView(plain.buffer, plain.byteOffset, plain.byteLength).getUint32(plain.length - 4, true);
    if (pad > plain.length - 4 || (!layout.padded && pad !== 0)) throw new DamagedError();
    return plain.subarray(0, plain.length - 4 - pad);
  }

  async function fetchRange(item, from, to) {
    for (let attempt = 0; ; attempt++) {
      try {
        const res = await request(linkId + '/' + item.o, { headers: { Range: 'bytes=' + from + '-' + to } });
        if (isGone(res.status)) throw new GoneError();
        if (res.status !== 206) throw new Error('status');
        const bytes = new Uint8Array(await res.arrayBuffer());
        if (bytes.length !== to - from + 1) throw new Error('short');
        return { bytes, total: totalOf(res) };
      } catch (error) {
        if (error instanceof GoneError || attempt >= RETRIES) throw error;
        await new Promise((resolve) => setTimeout(resolve, 400 * (attempt + 1)));
      }
    }
  }

  function totalOf(res) {
    const match = /\/(\d+)\s*$/.exec(res.headers.get('Content-Range') || '');
    return match ? Number(match[1]) : null;
  }

  // The header, the object's length and how the chunks lie, checked against the
  // size the manifest gives before a single range is answered.
  async function headOf(i) {
    if (heads.has(i)) return heads.get(i);
    const item = items.get(i);
    if (!item || !item.o || item.e !== 2) throw new GoneError();
    const pending = (async () => {
      const { bytes, total } = await fetchRange(item, 0, CHUNK_HEADER - 1);
      const layout = parseHeader(bytes);
      const length = total !== null ? total : item.oBytes;
      const body = length - CHUNK_HEADER;
      if (!(body >= AEAD_TAG + 4)) throw new DamagedError();
      const nonFinal = Math.floor((body - AEAD_TAG - 4) / layout.frame);
      if (body - nonFinal * layout.frame > layout.frame + 3) throw new DamagedError();
      if (Math.floor(item.size / layout.chunk) !== nonFinal) throw new DamagedError();
      return Object.assign(layout, { length, last: nonFinal });
    })();
    heads.set(i, pending);
    pending.catch(() => heads.delete(i));
    return pending;
  }

  function keepChunk(id, plain) {
    chunks.delete(id);
    chunks.set(id, plain);
    while (chunks.size > CHUNKS_KEPT) chunks.delete(chunks.keys().next().value);
  }

  // Plaintext bytes [start, end] of a v2 original, fetching and opening only the
  // chunks they fall in.
  async function range(message) {
    const i = message.i;
    try {
      const item = items.get(i);
      const layout = await headOf(i);
      const key = fileKeyOf(i);
      const start = Math.max(0, Math.floor(message.start));
      const end = Math.min(item.size - 1, Math.floor(message.end));
      if (!(end >= start)) return { status: 'none' };
      const first = Math.floor(start / layout.chunk);
      const last = Math.floor(end / layout.chunk);
      const plains = [];
      let missingFrom = -1;
      for (let index = first; index <= last; index++) {
        const kept = chunks.get(i + '/' + index);
        if (kept && missingFrom < 0) plains.push(kept);
        else if (missingFrom < 0) missingFrom = index;
      }
      if (missingFrom >= 0) {
        const from = CHUNK_HEADER + missingFrom * layout.frame;
        const to = last === layout.last ? layout.length - 1 : CHUNK_HEADER + (last + 1) * layout.frame - 1;
        const { bytes } = await fetchRange(item, from, to);
        let at = 0;
        for (let index = missingFrom; index <= last; index++) {
          const isFinal = index === layout.last;
          const frame = isFinal ? bytes.subarray(at) : bytes.subarray(at, at + layout.frame);
          at += frame.length;
          const plain = openChunk(layout, key, index, frame, isFinal).slice();
          keepChunk(i + '/' + index, plain);
          plains.push(plain);
        }
      }
      const offset = start - first * layout.chunk;
      const out = new Uint8Array(end - start + 1);
      let filled = 0;
      let skip = offset;
      for (const plain of plains) {
        if (skip >= plain.length) {
          skip -= plain.length;
          continue;
        }
        const take = Math.min(plain.length - skip, out.length - filled);
        out.set(plain.subarray(skip, skip + take), filled);
        filled += take;
        skip = 0;
        if (filled === out.length) break;
      }
      if (filled !== out.length) return { status: 'damaged' };
      return { status: 'ok', bytes: out, transfer: [out.buffer] };
    } catch (error) {
      return { status: error instanceof GoneError ? 'none' : error instanceof DamagedError ? 'damaged' : 'network' };
    }
  }

  async function rangeInfo(message) {
    try {
      const layout = await headOf(message.i);
      return { status: 'ok', piece: Math.max(layout.chunk, Math.floor(1024 * 1024 / layout.chunk) * layout.chunk) };
    } catch (error) {
      return { status: error instanceof GoneError ? 'none' : error instanceof DamagedError ? 'damaged' : 'network' };
    }
  }

  // ---- streams, chunk by chunk with the page saying when it has room

  async function readWithRetry(item, stream, onBytes) {
    let received = 0;
    for (let attempt = 0; ; attempt++) {
      if (stream.cancelled) return;
      let res;
      try {
        res = await request(linkId + '/' + item.o, received > 0
          ? { headers: { Range: 'bytes=' + received + '-' } }
          : {});
        if (!res.ok) {
          if (isGone(res.status)) throw new GoneError();
          throw new Error('status');
        }
        // A server that ignored the range starts from the top again.
        let skip = received > 0 && res.status === 200 ? received : 0;
        const reader = res.body.getReader();
        stream.reader = reader;
        for (;;) {
          const { done, value } = await reader.read();
          if (done) return;
          if (stream.cancelled) return;
          attempt = 0;
          if (skip > 0) {
            if (value.length <= skip) {
              skip -= value.length;
              continue;
            }
            const rest = value.subarray(skip);
            skip = 0;
            received += rest.length;
            await onBytes(rest);
            continue;
          }
          received += value.length;
          await onBytes(value);
        }
      } catch (error) {
        if (error instanceof GoneError || error instanceof DamagedError || attempt >= RETRIES) throw error;
        await new Promise((resolve) => setTimeout(resolve, 500 * (attempt + 1)));
      }
    }
  }

  async function decryptV2(item, key, stream, emit) {
    const header = new Uint8Array(CHUNK_HEADER);
    let headerFilled = 0;
    let layout = null;
    let buffer = null;
    let filled = 0;
    let index = 0;

    await readWithRetry(item, stream, async (bytes) => {
      let at = 0;
      if (headerFilled < CHUNK_HEADER) {
        const take = Math.min(CHUNK_HEADER - headerFilled, bytes.length);
        header.set(bytes.subarray(0, take), headerFilled);
        headerFilled += take;
        at = take;
        if (headerFilled < CHUNK_HEADER) return;
        layout = parseHeader(header);
        // A frame is not the last one as soon as more follows it than the
        // longest last frame could hold.
        buffer = new Uint8Array(layout.frame + 3 + 1);
      }
      while (at < bytes.length) {
        const take = Math.min(buffer.length - filled, bytes.length - at);
        buffer.set(bytes.subarray(at, at + take), filled);
        filled += take;
        at += take;
        if (filled < buffer.length) continue;
        const plain = openChunk(layout, key, index++, buffer.subarray(0, layout.frame), false);
        buffer.copyWithin(0, layout.frame, filled);
        filled -= layout.frame;
        await emit(plain);
      }
    });
    if (stream.cancelled) return;
    if (headerFilled < CHUNK_HEADER || filled < AEAD_TAG + 4) throw new DamagedError();
    await emit(openChunk(layout, key, index, buffer.subarray(0, filled), true));
  }

  async function decryptV1(item, key, stream, emit) {
    const header = new Uint8Array(24);
    let headerFilled = 0;
    let state = null;
    const buffer = new Uint8Array(V1_FRAME);
    let filled = 0;
    let finished = false;

    function pull(frame) {
      if (finished) throw new DamagedError();
      const out = sodium.crypto_secretstream_xchacha20poly1305_pull(state, frame);
      if (!out) throw new DamagedError();
      if (out.tag === sodium.crypto_secretstream_xchacha20poly1305_TAG_FINAL) finished = true;
      return out.message;
    }

    await readWithRetry(item, stream, async (bytes) => {
      let at = 0;
      if (headerFilled < 24) {
        const take = Math.min(24 - headerFilled, bytes.length);
        header.set(bytes.subarray(0, take), headerFilled);
        headerFilled += take;
        at = take;
        if (headerFilled < 24) return;
        state = sodium.crypto_secretstream_xchacha20poly1305_init_pull(header, key);
      }
      while (at < bytes.length) {
        const take = Math.min(V1_FRAME - filled, bytes.length - at);
        buffer.set(bytes.subarray(at, at + take), filled);
        filled += take;
        at += take;
        if (filled === V1_FRAME) {
          await emit(pull(buffer));
          filled = 0;
        }
      }
    });
    if (stream.cancelled) return;
    if (filled > 0) await emit(pull(buffer.subarray(0, filled)));
    if (!finished) throw new DamagedError();
  }

  async function runStream(message) {
    const sid = message.sid;
    const item = items.get(message.i);
    const stream = { cancelled: false, reader: null, resume: null };
    streams.set(sid, stream);
    const emit = (chunk) => new Promise((resolve) => {
      // Copied off the heap of the wasm build, then handed over whole.
      const owned = chunk.slice();
      stream.resume = resolve;
      send({ stream: sid, chunk: owned }, [owned.buffer]);
    });
    try {
      if (!item || !item.o) throw new GoneError();
      const key = fileKeyOf(message.i);
      if (item.e === 1) {
        await decryptV1(item, key, stream, emit);
      } else {
        await decryptV2(item, key, stream, emit);
      }
      send({ stream: sid, done: !stream.cancelled, cancelled: stream.cancelled });
    } catch (error) {
      send({
        stream: sid,
        error: error instanceof GoneError ? 'gone' : error instanceof DamagedError ? 'damaged' : 'network',
      });
    } finally {
      streams.delete(sid);
    }
  }

  // ---- a visitor's file, sealed for the owner alone

  const SEAL_MAGIC = [0x4f, 0x42, 0x43, 0x49, 0x01];

  function sealedSize(metaLength, size) {
    const pieces = Math.max(1, Math.ceil(size / SEAL_PIECE));
    const abytes = sodium.crypto_secretstream_xchacha20poly1305_ABYTES;
    return SEAL_MAGIC.length + sodium.crypto_box_SEALBYTES + 32 +
      sodium.crypto_secretstream_xchacha20poly1305_HEADERBYTES +
      metaLength + abytes + size + pieces * abytes;
  }

  // The first message is the JSON padded with spaces to 4 KiB, still JSON, so
  // a reader knows where it ends: messages on the wire carry no length.
  const META_BYTES = 4096;

  // [message.upload] is the id the page made for this file, 32 hex characters,
  // which the owner's app keeps and lists in the manifest once the file is in.
  function metaOf(message) {
    const file = message.file;
    const upload = typeof message.upload === 'string' && NAME.test(message.upload) ? message.upload : null;
    const encode = (nameLength, fromLength) => utf8.encode(JSON.stringify(Object.assign({
      v: 1,
      name: String(file.name || '').slice(0, nameLength),
      size: file.size,
      mime: String(file.type || '').slice(0, 100),
      lastModified: typeof file.lastModified === 'number' ? file.lastModified : null,
      from: String(message.from || '').slice(0, fromLength),
    }, upload ? { id: upload } : {})));
    let json = encode(400, 60);
    // Escaped characters take six bytes each; shorter names always fit.
    if (json.length > META_BYTES) json = encode(100, 60);
    const out = new Uint8Array(META_BYTES).fill(0x20);
    out.set(json);
    return out;
  }

  function checkUpload(message) {
    if (!add) return { status: 'off' };
    if (add.untilMs <= Date.now()) return { status: 'late' };
    const total = sealedSize(metaOf(message).length, message.file.size);
    return { status: total > add.maxBytes ? 'large' : 'ok', total };
  }

  // "OBCI" 1, the file key sealed to the link's public key, then a secretstream
  // whose first message says what the file is and whose others are the file in
  // pieces of 1 MiB, read a piece at a time. The page gets a blob to send and a
  // name nobody can guess.
  // Uploads the page asked to stop. [seal] looks between pieces.
  const stopped = new Set();

  function cancelSeal(message) {
    if (typeof message.upload === 'string') stopped.add(message.upload);
    return { status: 'ok' };
  }

  async function seal(message) {
    // A stop asked for earlier belonged to an earlier try of this file.
    stopped.delete(message.upload);
    const checked = checkUpload(message);
    if (checked.status !== 'ok') return checked;
    const file = message.file;
    const fileKey = sodium.crypto_secretstream_xchacha20poly1305_keygen();
    const parts = [new Uint8Array(SEAL_MAGIC), sodium.crypto_box_seal(fileKey, add.pk)];
    const { state, header } = sodium.crypto_secretstream_xchacha20poly1305_init_push(fileKey);
    parts.push(header);
    const TAG_MESSAGE = sodium.crypto_secretstream_xchacha20poly1305_TAG_MESSAGE;
    const TAG_FINAL = sodium.crypto_secretstream_xchacha20poly1305_TAG_FINAL;
    parts.push(sodium.crypto_secretstream_xchacha20poly1305_push(state, metaOf(message), null, TAG_MESSAGE));
    let done = 0;
    try {
      for (let at = 0; ; at += SEAL_PIECE) {
        const end = Math.min(file.size, at + SEAL_PIECE);
        const plain = new Uint8Array(await file.slice(at, end).arrayBuffer());
        if (stopped.delete(message.upload)) return { status: 'cancelled' };
        if (plain.length !== end - at) return { status: 'read' };
        const isFinal = end >= file.size;
        parts.push(new Blob([sodium.crypto_secretstream_xchacha20poly1305_push(
          state, plain, null, isFinal ? TAG_FINAL : TAG_MESSAGE)]));
        done = end;
        send({ progressOf: message.id, done, total: file.size });
        if (isFinal) break;
      }
    } catch (_) {
      return { status: 'read' };
    } finally {
      sodium.memzero(fileKey);
    }
    const blob = new Blob(parts, { type: 'application/octet-stream' });
    if (blob.size !== checked.total) return { status: 'read' };
    return { status: 'ok', blob, key: add.prefix + sodium.to_hex(sodium.randombytes_buf(16)) };
  }

  // ---- messages

  const calls = { init, fetchLock, unlock, remembered, openManifest, preview, range, rangeInfo, checkUpload, seal, cancelSeal };

  async function handle(message) {
    if (message.ack !== undefined) {
      const stream = streams.get(message.ack);
      if (stream && stream.resume) {
        const resume = stream.resume;
        stream.resume = null;
        resume();
      }
      return;
    }
    if (message.cancel !== undefined) {
      const stream = streams.get(message.cancel);
      if (stream) {
        stream.cancelled = true;
        if (stream.reader) stream.reader.cancel().catch(() => {});
        if (stream.resume) stream.resume();
      }
      return;
    }
    if (message.op === 'stream') {
      runStream(message);
      return;
    }
    let result;
    try {
      result = await calls[message.op](message);
    } catch (_) {
      result = { status: 'failed' };
    }
    const transfer = result.transfer;
    delete result.transfer;
    result.reply = message.id;
    send(result, transfer);
  }

  if (isWorker) {
    scope.onmessage = (event) => handle(event.data);
  } else {
    scope.__coreIn = handle;
  }
  sodium.ready.then(() => send({ ready: true }), () => send({ failed: true }));
})(this);
