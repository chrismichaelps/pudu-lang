// Writes Pudu.tmLanguage, the property-list form Sublime Text reads, from the VS Code grammar,
// so both editors colour Pudu from one source. `--check` exits non-zero when the file is stale.

const fs = require("fs");
const path = require("path");

const SOURCE = path.join(__dirname, "..", "vscode", "syntaxes", "pudu.tmLanguage.json");
const TARGET = path.join(__dirname, "Pudu.tmLanguage");

function escape(text) {
  return text.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
}

function plist(value, depth) {
  const pad = "\t".repeat(depth);
  if (Array.isArray(value)) {
    if (value.length === 0) return `${pad}<array/>`;
    return [`${pad}<array>`, ...value.map((each) => plist(each, depth + 1)), `${pad}</array>`].join("\n");
  }
  if (value && typeof value === "object") {
    const entries = Object.entries(value).filter(([key]) => key !== "$schema");
    const body = entries.flatMap(([key, each]) => [`${pad}\t<key>${escape(key)}</key>`, plist(each, depth + 1)]);
    return [`${pad}<dict>`, ...body, `${pad}</dict>`].join("\n");
  }
  if (typeof value === "boolean") return `${pad}<${value}/>`;
  if (typeof value === "number") return `${pad}<integer>${value}</integer>`;
  return `${pad}<string>${escape(String(value))}</string>`;
}

function render() {
  const grammar = JSON.parse(fs.readFileSync(SOURCE, "utf8"));
  const document = { fileTypes: ["pudu"], ...grammar };
  return [
    '<?xml version="1.0" encoding="UTF-8"?>',
    '<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">',
    '<plist version="1.0">',
    plist(document, 0),
    "</plist>",
    "",
  ].join("\n");
}

const output = render();
if (process.argv.includes("--check")) {
  const current = fs.existsSync(TARGET) ? fs.readFileSync(TARGET, "utf8") : "";
  if (current !== output) {
    console.error("editors/sublime/Pudu.tmLanguage is stale; run node editors/sublime/generate.js");
    process.exit(1);
  }
} else {
  fs.writeFileSync(TARGET, output);
}
