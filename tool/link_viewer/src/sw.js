// The link viewer's service worker. It answers one kind of request, a video the
// page plays while it loads: GET ./stream/<linkId>/<item>, a path that exists
// nowhere and never reaches the network. Each range of it is asked of the page
// that plays it, whose core fetches and opens only the chunks the range touches.
// Every other request goes on as if this worker were not here. It holds no key.
// It lives at links/viewer-sw.js and answers a ping with the version of the
// page it came with, so a page knows whether the worker in charge is its own.
'use strict';
const VERSION = '{{VERSION}}';
const STREAM = /^stream\/([0-9a-f]{32})\/(\d{1,9})$/;
const ASK_TIMEOUT = 60000;

self.addEventListener('install', () => self.skipWaiting());
self.addEventListener('activate', (event) => event.waitUntil(self.clients.claim()));

self.addEventListener('message', (event) => {
  const port = event.ports && event.ports[0];
  if (port && event.data && event.data.ping) port.postMessage({ pong: VERSION });
});

self.addEventListener('fetch', (event) => {
  const request = event.request;
  if (request.method !== 'GET') return;
  const scope = new URL(self.registration.scope);
  const url = new URL(request.url);
  if (url.origin !== scope.origin || !url.pathname.startsWith(scope.pathname)) return;
  const match = STREAM.exec(url.pathname.slice(scope.pathname.length));
  if (!match) return;
  event.respondWith(answer(event, match[1], Number(match[2])));
});

function ask(client, message) {
  return new Promise((resolve, reject) => {
    const channel = new MessageChannel();
    const timer = setTimeout(() => {
      channel.port1.close();
      reject(new Error('timeout'));
    }, ASK_TIMEOUT);
    channel.port1.onmessage = (event) => {
      clearTimeout(timer);
      channel.port1.close();
      const reply = event.data;
      if (!reply || reply.error) reject(new Error(reply ? reply.error : 'none'));
      else resolve(reply);
    };
    client.postMessage(Object.assign({ obscuraStream: 1 }, message), [channel.port2]);
  });
}

async function clientOf(event) {
  const id = event.clientId || event.resultingClientId;
  if (id) {
    const client = await self.clients.get(id);
    if (client) return client;
  }
  return null;
}

const refused = (status, headers) => new Response(null, { status, headers: headers || {} });

// What the page said about each video, so a player that asks for range after
// range gets its answer without a round trip first.
const known = new Map();

async function answer(event, linkId, item) {
  const client = await clientOf(event);
  if (!client) return refused(404);
  const id = client.id + '/' + linkId + '/' + item;
  let info = known.get(id);
  if (!info) {
    try {
      info = await ask(client, { op: 'size', linkId, item });
    } catch (_) {
      return refused(404);
    }
    known.set(id, info);
    if (known.size > 64) known.delete(known.keys().next().value);
  }
  const size = info.size;
  const piece = info.piece;
  const type = info.mime || 'application/octet-stream';
  const wanted = /^bytes=(\d*)-(\d*)$/.exec((event.request.headers.get('Range') || '').trim());
  let start = 0;
  let end = size - 1;
  let partial = false;
  if (wanted && (wanted[1] || wanted[2])) {
    partial = true;
    if (wanted[1]) {
      start = Number(wanted[1]);
      if (wanted[2]) end = Math.min(size - 1, Number(wanted[2]));
    } else {
      start = Math.max(0, size - Number(wanted[2]));
    }
    if (start >= size || end < start) {
      return refused(416, { 'Content-Range': 'bytes */' + size });
    }
  }
  let at = start;
  let cancelled = false;
  // Asked a piece at a time, as the player reads: a seek cancels this body and
  // starts another at the new place.
  const body = new ReadableStream({
    async pull(controller) {
      if (cancelled) return;
      if (at > end) {
        controller.close();
        return;
      }
      const to = Math.min(end, (Math.floor(at / piece) + 1) * piece - 1);
      let bytes;
      try {
        const reply = await ask(client, { op: 'read', linkId, item, start: at, end: to });
        bytes = new Uint8Array(reply.bytes);
        if (bytes.length !== to - at + 1) throw new Error('short');
      } catch (error) {
        if (!cancelled) controller.error(error);
        return;
      }
      if (cancelled) return;
      at = to + 1;
      controller.enqueue(bytes);
      if (at > end) controller.close();
    },
    cancel() {
      cancelled = true;
    },
  }, { highWaterMark: 1 });
  const headers = {
    'Content-Type': type,
    'Content-Length': String(end - start + 1),
    'Accept-Ranges': 'bytes',
    'Cache-Control': 'no-store',
  };
  if (partial) headers['Content-Range'] = 'bytes ' + start + '-' + end + '/' + size;
  return new Response(body, { status: partial ? 206 : 200, headers });
}
