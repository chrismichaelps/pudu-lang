const fs = require("fs");
const os = require("os");
const path = require("path");
const { StatusBarAlignment, commands, window, workspace } = require("vscode");
const { LanguageClient, TransportKind } = require("vscode-languageclient/node");
const { docMiddleware } = require("./docs");

let client;
let output;
let statusBar;
let watchers = [];
let manifestRestartTimer;

/**
 * Expand a leading `~/` to the user's home directory so settings like
 * `~/.local/bin/pudu` work across platforms.
 */
function expandHome(value) {
  if (typeof value !== "string") {
    return value;
  }
  if (value === "~") {
    return os.homedir();
  }
  if (value.startsWith("~/") || value.startsWith("~\\")) {
    return path.join(os.homedir(), value.slice(2));
  }
  return value;
}

function isExecutable(filePath) {
  try {
    const stat = fs.statSync(filePath);
    if (!stat.isFile()) {
      return false;
    }
    if (process.platform === "win32") {
      return true;
    }
    fs.accessSync(filePath, fs.constants.X_OK);
    return true;
  } catch {
    return false;
  }
}

/**
 * Candidate directories where Pudu is commonly installed. GUI editors on macOS
 * and Linux frequently inherit a minimal PATH that omits `~/.local/bin`, so
 * checking these avoids failing to launch `pudu lsp` after an upgrade.
 */
function standardBinDirs() {
  const home = os.homedir();
  if (process.platform === "win32") {
    const localAppData = process.env.LOCALAPPDATA || path.join(home, "AppData", "Local");
    return [
      path.join(localAppData, "pudu", "bin"),
      path.join(home, ".local", "bin"),
      path.join(home, ".pudu", "bin"),
    ];
  }
  return [
    path.join(home, ".local", "bin"),
    path.join(home, ".pudu", "bin"),
    path.join(home, ".cabal", "bin"),
    "/opt/homebrew/bin",
    "/usr/local/bin",
  ];
}

/**
 * Resolve the compiler binary to run as `<command> lsp`.
 *
 * Explicit paths are respected verbatim (with `~/` expansion). When left at the
 * default `"pudu"`, search PATH first and then fall back to standard install
 * directories so a freshly installed `pudu` in `~/.local/bin` is always found.
 */
function resolveServerCommand(configured, env = process.env) {
  const trimmed = (configured || "pudu").trim() || "pudu";
  const expanded = expandHome(trimmed);

  // Explicit path or anything containing a path separator is used directly.
  if (expanded !== "pudu" && expanded !== "pudu.exe") {
    return expanded;
  }

  const exeNames = process.platform === "win32" ? ["pudu.exe", "pudu.cmd", "pudu"] : ["pudu"];
  const pathEntries = (env.PATH || "").split(path.delimiter).filter(Boolean);
  const searchDirs = [...pathEntries, ...standardBinDirs()];
  const seen = new Set();

  for (const dir of searchDirs) {
    const resolvedDir = path.resolve(dir);
    if (seen.has(resolvedDir)) {
      continue;
    }
    seen.add(resolvedDir);
    for (const exe of exeNames) {
      const candidate = path.join(resolvedDir, exe);
      if (isExecutable(candidate)) {
        return candidate;
      }
    }
  }

  return expanded;
}

/**
 * Build a child process environment whose PATH includes the resolved server's
 * directory and standard user install directories.
 */
function serverEnv(resolvedCommand, baseEnv = process.env) {
  const extraDirs = [];
  if (path.isAbsolute(resolvedCommand)) {
    extraDirs.push(path.dirname(resolvedCommand));
  }
  extraDirs.push(...standardBinDirs());

  const existing = (baseEnv.PATH || "").split(path.delimiter).filter(Boolean);
  const merged = [];
  const seen = new Set();
  for (const dir of [...extraDirs, ...existing]) {
    if (!seen.has(dir)) {
      seen.add(dir);
      merged.push(dir);
    }
  }
  return { ...baseEnv, PATH: merged.join(path.delimiter) };
}

function updateStatus(text, tooltip) {
  if (!statusBar) {
    return;
  }
  statusBar.text = text;
  statusBar.tooltip = tooltip;
  const active = window.activeTextEditor;
  if (active && active.document && active.document.languageId === "pudu") {
    statusBar.show();
  } else {
    statusBar.hide();
  }
}

function scheduleManifestRestart(reason) {
  if (manifestRestartTimer) {
    clearTimeout(manifestRestartTimer);
  }
  manifestRestartTimer = setTimeout(() => {
    manifestRestartTimer = undefined;
    if (output) {
      output.appendLine(`[pudu] ${reason}; restarting language server.`);
    }
    restart();
  }, 400);
}

function disposeWatchers() {
  for (const watcher of watchers) {
    watcher.dispose();
  }
  watchers = [];
}

/**
 * Start the server and hand it every `.pudu` document.
 *
 * The server is the compiler itself — `pudu lsp` — rather than a separate
 * analyser, so the editor and the command line can never disagree about what a
 * program means.
 */
async function activate(context) {
  // A second activation would leave the first server with nothing to stop it.
  if (client) {
    return;
  }

  // One channel for the whole session, so a restart appends to what the
  // reader was already looking at instead of opening a second panel.
  output = window.createOutputChannel("Pudu");
  statusBar = window.createStatusBarItem(StatusBarAlignment.Right, 100);
  statusBar.command = "pudu.restartServer";

  context.subscriptions.push(
    output,
    statusBar,
    commands.registerCommand("pudu.restartServer", restart),
    window.onDidChangeActiveTextEditor(() => {
      if (client) {
        const version = client.initializeResult?.serverInfo?.version;
        const label = version ? `Pudu ${version}` : "Pudu";
        updateStatus(label, "Click to restart the Pudu language server");
      }
    }),
    // A new compiler path names a different server; the running one is stale.
    workspace.onDidChangeConfiguration(change => {
      if (change.affectsConfiguration("pudu.serverPath")) {
        restart();
      }
    }),
    { dispose: () => stop() }
  );

  await start();
}

async function start() {
  const configured = workspace.getConfiguration("pudu").get("serverPath") || "pudu";
  const resolved = resolveServerCommand(configured);
  output.appendLine(`[pudu] Starting language server: ${resolved} lsp`);
  updateStatus("Pudu (starting…)", `Starting ${resolved} lsp`);

  const puduWatcher = workspace.createFileSystemWatcher("**/*.pudu");
  const manifestWatcher = workspace.createFileSystemWatcher("**/{pudu.toml,pudu.lock}");
  manifestWatcher.onDidChange(() => scheduleManifestRestart("pudu.toml / pudu.lock changed"));
  manifestWatcher.onDidCreate(() => scheduleManifestRestart("pudu.toml / pudu.lock created"));
  manifestWatcher.onDidDelete(() => scheduleManifestRestart("pudu.toml / pudu.lock deleted"));
  watchers = [puduWatcher, manifestWatcher];

  const server = {
    command: resolved,
    args: ["lsp"],
    transport: TransportKind.stdio,
    options: { env: serverEnv(resolved) },
  };

  const candidate = new LanguageClient(
    "pudu",
    "Pudu",
    { run: server, debug: server },
    {
      documentSelector: [
        { scheme: "file", language: "pudu" },
        { scheme: "untitled", language: "pudu" },
      ],
      synchronize: { fileEvents: [puduWatcher, manifestWatcher] },
      outputChannel: output,
      middleware: docMiddleware,
    }
  );

  try {
    await candidate.start();
    client = candidate;
    const version = candidate.initializeResult?.serverInfo?.version;
    const label = version ? `Pudu ${version}` : "Pudu";
    output.appendLine(`[pudu] Ready (${label})`);
    updateStatus(label, `${label} (${resolved}) — click to restart`);
  } catch (failure) {
    disposeWatchers();
    output.appendLine(`[pudu] Failed to start \`${resolved} lsp\`: ${String(failure)}`);
    updateStatus("Pudu (stopped)", `Failed to start ${resolved} lsp — click to retry`);
    const choice = await window.showErrorMessage(
      `Pudu: could not start \`${resolved} lsp\`. Set \`pudu.serverPath\` to the compiler, or install pudu on your PATH.`,
      "Open Output",
      "Configure Path"
    );
    if (choice === "Open Output") {
      output.show(true);
    } else if (choice === "Configure Path") {
      commands.executeCommand("workbench.action.openSettings", "pudu.serverPath");
    }
  }
}

async function stop() {
  if (manifestRestartTimer) {
    clearTimeout(manifestRestartTimer);
    manifestRestartTimer = undefined;
  }
  disposeWatchers();
  if (!client) {
    return;
  }
  const stopping = client;
  client = undefined;
  try {
    await stopping.stop();
  } catch {
    // A server that already exited has nothing left to stop.
  }
}

/**
 * Stop the running server and start the configured one: what a reader wants
 * after rebuilding the compiler, without reloading the window.
 */
async function restart() {
  await stop();
  await start();
}

async function deactivate() {
  await stop();
}

module.exports = { activate, deactivate, resolveServerCommand, expandHome, serverEnv };
