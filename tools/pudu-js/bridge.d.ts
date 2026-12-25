/** How a call to the program failed. */
export type PuduErrorKind = 'unknown-command' | 'denied' | 'invalid-arguments' | 'failed' | 'internal' | 'transport';

/** A failed call, carrying the program's own explanation. */
export interface PuduError extends Error {
  readonly kind: PuduErrorKind;
  readonly command: string;
  /** Where in the arguments decoding stopped, such as `.items[2].name`. */
  readonly path: string;
}

/** Ordered messages the program sends for one call. */
export interface Channel<T> {
  readonly id: number;
  onmessage: ((message: T) => void) | null;
  onclose: (() => void) | null;
  close(): void;
}

/** One event the program emitted. */
export interface PuduEvent<T> {
  readonly event: string;
  readonly payload: T;
}

/** What a window is doing, as `window.state()` answers and `pudu:window-state` events carry. */
export interface PuduWindowState {
  readonly minimized: boolean;
  readonly maximized: boolean;
  readonly fullscreen: boolean;
  readonly visible: boolean;
  readonly focused: boolean;
  /** Device pixels per point, in thousandths. */
  readonly scale: number;
  readonly theme: 'light' | 'dark';
}

/** The page's own window. Each action needs a capability granting `window:<action>`. */
export interface PuduWindow {
  minimize(): Promise<null>;
  unminimize(): Promise<null>;
  maximize(): Promise<null>;
  unmaximize(): Promise<null>;
  toggleMaximize(): Promise<null>;
  show(): Promise<null>;
  hide(): Promise<null>;
  focus(): Promise<null>;
  center(): Promise<null>;
  close(): Promise<null>;
  setTitle(title: string): Promise<null>;
  setSize(width: number, height: number): Promise<null>;
  setMinSize(width: number, height: number): Promise<null>;
  setMaxSize(width: number, height: number): Promise<null>;
  setPosition(x: number, y: number): Promise<null>;
  setFullscreen(wanted: boolean): Promise<null>;
  setAlwaysOnTop(wanted: boolean): Promise<null>;
  setDecorations(wanted: boolean): Promise<null>;
  setResizable(wanted: boolean): Promise<null>;
  setClosable(wanted: boolean): Promise<null>;
  setMinimizable(wanted: boolean): Promise<null>;
  setMaximizable(wanted: boolean): Promise<null>;
  setContentProtected(wanted: boolean): Promise<null>;
  setKeepActive(wanted: boolean): Promise<null>;
  setTitleBar(style: 'visible' | 'transparent' | 'overlay'): Promise<null>;
  requestAttention(critical?: boolean): Promise<null>;
  setBadge(label: string | null): Promise<null>;
  setVibrancy(material: 'none' | 'sidebar' | 'hud' | 'popover' | 'sheet' | 'under-window' | 'mica' | 'acrylic' | 'tabbed'): Promise<null>;
  /** The last observed backend snapshot; also requests a native state refresh. */
  state(): Promise<PuduWindowState>;
}

/** One recorded IPC call captured by the DevTools IPC Inspector. */
export interface PuduIpcRecord {
  readonly command: string;
  readonly ok: boolean;
  readonly errorKind: PuduErrorKind | null;
  readonly durationMs: number;
  /** What the program took to answer, without the trip; null when it did not say. */
  readonly programMs: number | null;
  readonly requestBytes: number;
  readonly responseBytes: number;
  readonly timestamp: number;
}

/** One recorded fetch call captured by the DevTools Network Inspector. */
export interface PuduNetworkRecord {
  readonly url: string;
  readonly method: string;
  readonly status: number;
  readonly ok: boolean;
  readonly credentials: string;
  readonly durationMs: number;
  readonly timestamp: number;
}

/** Programmatic DevTools controls, live IPC Inspector, and Network Inspector. */
export interface PuduDevtools {
  readonly enabled: boolean;
  open(): Promise<{ action: string }>;
  close(): Promise<{ action: string }>;
  toggle(): Promise<{ action: string }>;
  state(): Promise<{ action: string }>;
  ipcHistory(): PuduIpcRecord[];
  clearIpcHistory(): void;
  onIpc(handler: (record: PuduIpcRecord) => void): () => void;
  networkHistory(): PuduNetworkRecord[];
  clearNetworkHistory(): void;
  onNetwork(handler: (record: PuduNetworkRecord) => void): () => void;
}

/** Capability-gated OS integration controls (`pudu:os`). */
export interface PuduOs {
  notify(id: string, title: string, body?: string, subtitle?: string, sound?: boolean): Promise<{ ok: boolean }>;
  readClipboard(id: string): Promise<{ ok: boolean }>;
  /** Asks the OS to verify the person; the answer arrives as a `pudu:verified` event `{ id, outcome }`
   *  where outcome is `verified`, `cancelled`, `unavailable` or `failed`. */
  verify(id: string, reason: string): Promise<{ ok: boolean }>;
  writeClipboard(text: string): Promise<{ ok: boolean }>;
  writeClipboardHtml(html: string, text?: string): Promise<{ ok: boolean }>;
  clearClipboard(): Promise<{ ok: boolean }>;
  listDisplays(id: string): Promise<{ ok: boolean }>;
  watchPower(enable?: boolean): Promise<{ ok: boolean }>;
  openExternal(url: string): Promise<{ ok: boolean }>;
}

/** A file drop onto the page, as `pudu:drop` events carry. */
export interface PuduDrop {
  readonly phase: 'enter' | 'over' | 'drop' | 'leave';
  readonly x: number;
  readonly y: number;
  readonly paths: string[];
}

export interface PuduBridge {
  invoke<T>(command: string, args?: unknown, options?: { channel?: { readonly id: number } }): Promise<T>;
  listen<T>(event: string, handler: (message: PuduEvent<T>) => void): () => void;
  once<T>(event: string, handler: (message: PuduEvent<T>) => void): () => void;
  emit(event: string, payload?: unknown): Promise<null>;
  readonly Channel: new <T>(onmessage?: (message: T) => void) => Channel<T>;
  readonly PuduError: new (envelope: { kind: PuduErrorKind; message: string; command: string; path?: string }) => PuduError;
  /** The label of the view this page runs in. */
  readonly label: string;
  /** The window this page runs in. */
  readonly window: PuduWindow;
  /** Programmatic DevTools and live IPC Inspector. */
  readonly devtools: PuduDevtools;
  /** Capability-gated OS integration API (notifications, clipboard, displays, power, external URLs). */
  readonly os: PuduOs;
}

declare global {
  interface Window {
    readonly __pudu: PuduBridge;
  }
}
