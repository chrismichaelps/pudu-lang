// The page side of a Pudu Desktop application, injected before any page
// script runs. The program appends the call with this view's configuration;
// the invoke key stays inside this closure and is never reachable from the page.
(function (config) {
  'use strict';
  if (window.__pudu) return;

  const IPC = 'pudu://app/.pudu/ipc/';
  // The origin of the document this bridge was injected into, fixed now so a
  // call still in flight when the view navigates cannot be credited to the next page.
  const ORIGIN = location.protocol + '//' + location.host;
  const listeners = new Map();
  const channels = new Map();
  const ipcListeners = new Set();
  const ipcRecords = [];
  const netListeners = new Set();
  const netRecords = [];
  const HISTORY_LIMIT = 200;
  const devtoolsEnabled = Boolean(config.dev || config.devtools);
  const nowMs = () => (typeof performance !== 'undefined' && typeof performance.now === 'function' ? performance.now() : Date.now());
  const roundMs = (value) => Math.round(value * 100) / 100;
  const nativeFetch = typeof fetch === 'function' ? fetch.bind(window) : null;
  let nextChannel = 1;

  function byteLength(payload) {
    if (payload == null) return 0;
    if (typeof payload === 'string') return payload.length;
    if (payload instanceof ArrayBuffer) return payload.byteLength;
    if (ArrayBuffer.isView(payload)) return payload.byteLength;
    return 0;
  }

  // What the program itself took to answer, when it says so.
  function programTime(response) {
    const said = response && response.headers.get('Server-Timing');
    const found = said && /pudu;dur=([0-9.]+)/.exec(said);
    return found ? Number(found[1]) : null;
  }

  function recordIpc(entry) {
    if (!devtoolsEnabled && ipcListeners.size === 0) return;
    ipcRecords.push(entry);
    if (ipcRecords.length > HISTORY_LIMIT) ipcRecords.shift();
    for (const handler of Array.from(ipcListeners)) {
      try { handler(entry); } catch (problem) { console.error(problem); }
    }
  }

  function recordNet(entry) {
    if (!devtoolsEnabled && netListeners.size === 0) return;
    netRecords.push(entry);
    if (netRecords.length > HISTORY_LIMIT) netRecords.shift();
    for (const handler of Array.from(netListeners)) {
      try { handler(entry); } catch (problem) { console.error(problem); }
    }
  }

  class PuduError extends Error {
    constructor(envelope) {
      super(envelope.message);
      this.name = 'PuduError';
      this.kind = envelope.kind;
      this.command = envelope.command;
      this.path = envelope.path || '';
    }
  }

  class Channel {
    constructor(onmessage) {
      this.id = nextChannel++;
      this.onmessage = onmessage || null;
      this.onclose = null;
      channels.set(this.id, this);
    }
    close() {
      channels.delete(this.id);
    }
  }

  function encode(args) {
    if (args instanceof ArrayBuffer || ArrayBuffer.isView(args)) {
      return [args, 'application/octet-stream'];
    }
    return [JSON.stringify(args === undefined ? null : args), 'application/json'];
  }

  async function failure(response, command) {
    try {
      return new PuduError(await response.json());
    } catch (_) {
      return new PuduError({ kind: 'internal', message: response.statusText || String(response.status), command });
    }
  }

  async function invoke(command, args, options) {
    const started = nowMs();
    const stamp = Date.now();
    const [body, type] = encode(args);
    const reqBytes = byteLength(body);
    const headers = { 'Content-Type': type, 'Pudu-Invoke-Key': config.key, 'Pudu-Origin': ORIGIN };
    if (options && options.channel) headers['Pudu-Channel'] = String(options.channel.id);
    let response;
    try {
      response = await (nativeFetch || fetch)(IPC + encodeURIComponent(command), { method: 'POST', body, headers });
    } catch (cause) {
      const err = new PuduError({ kind: 'transport', message: String(cause), command });
      recordIpc({ command, ok: false, errorKind: err.kind, durationMs: roundMs(nowMs() - started), programMs: null, requestBytes: reqBytes, responseBytes: 0, timestamp: stamp });
      throw err;
    }
    const programMs = programTime(response);
    if (!response.ok) {
      const err = await failure(response, command);
      recordIpc({ command, ok: false, errorKind: err.kind, durationMs: roundMs(nowMs() - started), programMs, requestBytes: reqBytes, responseBytes: 0, timestamp: stamp });
      throw err;
    }
    const kind = response.headers.get('Content-Type') || '';
    if (kind.startsWith('application/octet-stream')) {
      const buf = await response.arrayBuffer();
      recordIpc({ command, ok: true, errorKind: null, durationMs: roundMs(nowMs() - started), programMs, requestBytes: reqBytes, responseBytes: byteLength(buf), timestamp: stamp });
      return buf;
    }
    const text = await response.text();
    recordIpc({ command, ok: true, errorKind: null, durationMs: roundMs(nowMs() - started), programMs, requestBytes: reqBytes, responseBytes: text.length, timestamp: stamp });
    return text.length === 0 ? null : JSON.parse(text);
  }

  function listen(event, handler) {
    if (!listeners.has(event)) listeners.set(event, new Set());
    listeners.get(event).add(handler);
    return () => listeners.get(event).delete(handler);
  }

  function once(event, handler) {
    const stop = listen(event, (message) => {
      stop();
      handler(message);
    });
    return stop;
  }

  function emit(event, payload) {
    return invoke('pudu:emit', { event, payload: payload === undefined ? null : payload });
  }

  function deliverEvent(event, payload) {
    for (const handler of Array.from(listeners.get(event) || [])) {
      try {
        handler({ event, payload });
      } catch (problem) {
        console.error(problem);
      }
    }
  }

  function deliverChannel(id, payload) {
    const channel = channels.get(id);
    if (channel && channel.onmessage) channel.onmessage(payload);
  }

  function closeChannel(id) {
    const channel = channels.get(id);
    channels.delete(id);
    if (channel && channel.onclose) channel.onclose();
  }

  function reloadStyles() {
    const stamp = String(Date.now());
    for (const link of Array.from(document.querySelectorAll('link[rel="stylesheet"]'))) {
      const url = new URL(link.href);
      url.searchParams.set('pudu-reload', stamp);
      link.href = url.toString();
    }
  }

  // Native window interaction uses the platform message channel. The adapter
  // checks authority and any required physical input state.
  function native(message) {
    const handlers = window.webkit && window.webkit.messageHandlers;
    if (handlers && handlers.puduWindowAuthorized) handlers.puduWindowAuthorized.postMessage(JSON.stringify({ action: message, key: config.key, origin: ORIGIN }));
    else if (handlers && handlers.puduWindow) handlers.puduWindow.postMessage(message);
    else if (window.chrome && window.chrome.webview) window.chrome.webview.postMessage('pudu:' + message);
  }

  document.addEventListener(
    'mousedown',
    (event) => {
      if (event.button !== 0 || !event.target || !event.target.closest) return;
      if (!event.target.closest('[data-pudu-drag-region]')) return;
      if (event.target.closest('a, button, input, select, textarea, [contenteditable], [data-pudu-no-drag]')) return;
      event.preventDefault();
      native(event.detail === 2 ? 'toggle-maximize' : 'drag');
    },
    true,
  );

  function control(action, ...values) {
    return invoke('pudu:window', { action, values: values.map(String) });
  }

  const windowApi = Object.freeze({
    minimize: () => control('minimize'),
    unminimize: () => control('unminimize'),
    maximize: () => control('maximize'),
    unmaximize: () => control('unmaximize'),
    toggleMaximize: () => control('toggle-maximize'),
    show: () => control('show'),
    hide: () => control('hide'),
    focus: () => control('focus'),
    center: () => control('center'),
    close: () => control('close'),
    setTitle: (title) => control('title', title),
    setSize: (width, height) => control('size', width, height),
    setMinSize: (width, height) => control('min-size', width, height),
    setMaxSize: (width, height) => control('max-size', width, height),
    setPosition: (x, y) => control('position', x, y),
    setFullscreen: (wanted) => control('fullscreen', wanted),
    setAlwaysOnTop: (wanted) => control('always-on-top', wanted),
    setDecorations: (wanted) => control('decorations', wanted),
    setResizable: (wanted) => control('resizable', wanted),
    setClosable: (wanted) => control('closable', wanted),
    setMinimizable: (wanted) => control('minimizable', wanted),
    setMaximizable: (wanted) => control('maximizable', wanted),
    setContentProtected: (wanted) => control('content-protected', wanted),
    setKeepActive: (wanted) => control('keep-active', wanted),
    setTitleBar: (style) => control('titlebar', style),
    requestAttention: (critical) => control('attention', Boolean(critical)),
    setBadge: (label) => control('badge', label == null ? '' : label),
    setVibrancy: (material) => control('vibrancy', material),
    state: () => control('state'),
  });

  const devtoolsApi = Object.freeze({
    enabled: devtoolsEnabled,
    open: () => invoke('pudu:devtools', { action: 'open' }),
    close: () => invoke('pudu:devtools', { action: 'close' }),
    toggle: () => invoke('pudu:devtools', { action: 'toggle' }),
    state: () => invoke('pudu:devtools', { action: 'state' }),
    ipcHistory: () => ipcRecords.slice(),
    clearIpcHistory: () => { ipcRecords.length = 0; },
    onIpc: (handler) => {
      ipcListeners.add(handler);
      return () => ipcListeners.delete(handler);
    },
    networkHistory: () => netRecords.slice(),
    clearNetworkHistory: () => { netRecords.length = 0; },
    onNetwork: (handler) => {
      netListeners.add(handler);
      return () => netListeners.delete(handler);
    },
  });

  function report(level, message, source, line, column, stack) {
    invoke('pudu:console', {
      level,
      message: String(message),
      source: source || '',
      line: line || 0,
      column: column || 0,
      stack: stack || '',
    }).catch(() => {});
  }

  if (devtoolsEnabled) {
    window.addEventListener(
      'keydown',
      (event) => {
        const inspect =
          event.key === 'F12' ||
          (event.metaKey && event.altKey && event.code === 'KeyI') ||
          (event.ctrlKey && event.shiftKey && event.code === 'KeyI');
        if (!inspect) return;
        event.preventDefault();
        invoke('pudu:devtools', null).catch(() => {});
      },
      true,
    );
    if (nativeFetch) {
      window.fetch = async function puduInspectedFetch(input, init) {
        const url = typeof input === 'string' ? input : (input && input.url) || String(input);
        if (url.startsWith(IPC)) return nativeFetch(input, init);
        const method = ((init && init.method) || (input && input.method) || 'GET').toUpperCase();
        const credentials = (init && init.credentials) || (input && input.credentials) || 'same-origin';
        const started = nowMs();
        const stamp = Date.now();
        try {
          const response = await nativeFetch(input, init);
          recordNet({ url, method, status: response.status, ok: response.ok, credentials, durationMs: roundMs(nowMs() - started), timestamp: stamp });
          return response;
        } catch (cause) {
          recordNet({ url, method, status: 0, ok: false, credentials, durationMs: roundMs(nowMs() - started), timestamp: stamp });
          throw cause;
        }
      };
    }
  }

  if (config.dev) {
    for (const level of ['error', 'warn']) {
      const original = console[level].bind(console);
      console[level] = (...parts) => {
        original(...parts);
        report(level, parts.map((part) => (part instanceof Error ? part.stack || part.message : String(part))).join(' '));
      };
    }
    window.addEventListener('error', (event) => {
      report('error', event.message, event.filename, event.lineno, event.colno, event.error && event.error.stack);
    });
    window.addEventListener('unhandledrejection', (event) => {
      const reason = event.reason;
      report('error', reason instanceof Error ? reason.message : String(reason), '', 0, 0, reason && reason.stack);
    });
  }

  const osCall = (kind, extra = {}) => invoke('pudu:os', { kind, ...extra });
  const osApi = Object.freeze({
    notify: (id, title, body = '', subtitle = '', sound = true) => osCall('notify', { id, title, body, subtitle, sound }),
    readClipboard: (id) => osCall('clipboard-read', { id }),
    verify: (id, reason) => osCall('verify', { id, reason }),
    writeClipboard: (text) => osCall('clipboard-write', { text }),
    writeClipboardHtml: (html, text = '') => osCall('clipboard-write-html', { html, text }),
    clearClipboard: () => osCall('clipboard-clear'),
    listDisplays: (id) => osCall('displays', { id }),
    watchPower: (enable = true) => osCall('power-watch', { enable }),
    openExternal: (url) => osCall('open-external', { url }),
  });

  Object.defineProperty(window, '__pudu', {
    value: Object.freeze({
      invoke,
      listen,
      once,
      emit,
      Channel,
      PuduError,
      label: config.label,
      window: windowApi,
      devtools: devtoolsApi,
      os: osApi,
      __event: deliverEvent,
      __channel: deliverChannel,
      __close: closeChannel,
      __reloadStyles: reloadStyles,
    }),
    writable: false,
    configurable: false,
  });
})
